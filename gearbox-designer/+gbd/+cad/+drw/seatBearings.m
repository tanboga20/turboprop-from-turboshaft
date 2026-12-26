function part = seatBearings(part, P, res)
%SEATBEARINGS What sits on the bearing seats of a part, runs on its raceways and carries it.
%   part = gbd.cad.drw.seatBearings(part, P)
%   part = gbd.cad.drw.seatBearings(part, P, res)
%     P    the part plan the part comes from (gbd.cad.partPlan), with all its bearings
%     res  the gbd.run result of the design, for the loads of the bearings
%
%   The surfaces get the fields that gbd.cad.drw.proposals and notesOf read:
%     bearing   of a bearing seat 'roller', 'ball' or 'qj' (a four-point contact ball
%               bearing): the bearing on the axis of the seat with at least half of its
%               width in it; of a raceway 'roller' when the plan has the rollers of its
%               stage, else 'plain', as a plain planet bearing has none. '' for no bearing and
%               for any other surface
%     load      of a bearing seat, with res: 'light', 'normal' or 'heavy' by P/C as
%               gbd.calc.fits.seat has it, '' when the design gives no load. P is the
%               largest equivalent load of the mission, C the rating of the selected bearing
%               or, without a selection, the one the design requires (gbd.arch.parts)
%     seat      of a bearing seat, with res: the tolerance class of the design where it is
%               tighter than the makers' tables have it, as the ring would get loose when it is hot
%               (gbd.size.running); '' for the class of the tables
%     on        'spline' for a gear bore or the hub bore of a carrier with at least half of
%               its length on a splined seat of the part it sits on (P.layout.seats); else ''
%     rollers   of the raceway of a planet or its pin with rollers: bearing.wants of these
%               rollers (gbd.cad.plan.orders); else []
%     psi       of a raceway of a plain bearing the relative clearance the design was sized
%               with (gbd.arch.stage.plainOptions; without res its default), else NaN
%     spline    of a spline whose teeth are chosen (P.layout.coupling: those of the coupling, of the
%               part it sits in and of the propeller shaft) its number of teeth z, module m
%               [mm], and of the outer teeth crown_R and crown_drop [mm], NaN for the inner
%               ones; [] for any other surface
%   The outside of a liner becomes a liner_outer here and the hole of the housing it fills a
%   liner_bore, without a bearing: the ring of the bearing sits in the liner, whose own bore has
%   its class.
%   The places are those of the first instance of the part.

TOL = 1e-3;                             % mm
s = part.surfaces;
[s.bearing] = deal('');
[s.load] = deal('');
[s.seat] = deal('');
[s.on] = deal('');
[s.rollers] = deal([]);
[s.psi] = deal(NaN);
[s.spline] = deal([]);
plain = gbd.arch.stage.plainPlanet();
isRollers = startsWith({P.parts.id}, 'planet_rollers');
rings = P.parts(strcmp({P.parts.kind}, 'bearing') & ~isRollers);
loads = [];
if nargin > 2
    loads = gbd.arch.parts(res).bearings;
    plain = gbd.arch.stage.plainOptions(res.R.in);
end
splines = splinesUnder(part, P);
for k = 1:numel(s)
    if strcmp(s(k).type, 'gear_bore') || strcmp(s(k).type, 'seat') && strcmp(part.kind, 'carrier')
        z = part.instances(1).t(3) + [s(k).z0, s(k).z1];
        if any(min(z(2), splines(:, 2)) - max(z(1), splines(:, 1)) >= diff(z) / 2)
            s(k).on = 'spline';
        end
    elseif strcmp(s(k).type, 'raceway')
        stage = regexp(part.id, '\d$', 'match', 'once');
        kind = {'plain', 'roller'};
        its = P.parts(strcmp({P.parts.id}, ['planet_rollers' stage]));
        s(k).bearing = kind{1 + ~isempty(its)};
        if ~isempty(its) && isfield(its(1).bearing, 'wants') && ~isempty(its(1).bearing.wants.play_um)
            s(k).rollers = its(1).bearing.wants;
        end
        if isempty(its)
            s(k).psi = plain.psi;
        end
    elseif startsWith(s(k).type, 'bearing_seat')
        at = part.instances(1);
        c = at.t + (at.R * [s(k).center, 0].').';
        z = at.t(3) + [s(k).z0, s(k).z1];
        for r = reshape(rings, 1, [])
            t = vertcat(r.instances.t);
            on = hypot(t(:, 1) - c(1), t(:, 2) - c(2)) < TOL;
            inside = min(z(2), t(:, 3) + r.bearing.B) - max(z(1), t(:, 3));
            if any(on & inside >= r.bearing.B / 2)
                kind = regexp(r.id, '(?<=_)(roller|ball|qj)(?=_|$)', 'match', 'once');
                s(k).bearing = kind;
                s(k).load = loadOf(r, kind, loads);
                if nargin > 2 && strcmp(s(k).type, 'bearing_seat_shaft')
                    own = gbd.size.runningOf(res, r.id);
                    if ~isempty(own) && ~strcmp(own.seat, own.seat_from)
                        s(k).seat = own.seat;
                    end
                end
            end
        end
    end
end
for k = 1:numel(s)
    s(k).spline = teethOf(part, s(k), P);
end
s = atLiners(part, s, P, TOL);
part.surfaces = s;
end

function s = atLiners(part, s, P, TOL)
% The press fit of a liner: its outside and the hole of the housing it fills.
if strcmp(part.kind, 'liner')
    [s(strcmp({s.type}, 'outer_seat')).type] = deal('liner_outer');
elseif strcmp(part.kind, 'housing')
    t0 = part.instances(1).t;
    for q = P.parts(strcmp({P.parts.kind}, 'liner'))
        value = @(name) q.params(strcmp({q.params.name}, name)).value;
        for i = reshape(q.instances, 1, [])
            for k = find(strcmp({s.type}, 'bearing_seat_housing'))
                shared = min(t0(3) + s(k).z1, i.t(3) + value('L')) - max(t0(3) + s(k).z0, i.t(3));
                if norm(t0(1:2) + s(k).center - i.t(1:2)) < TOL && abs(s(k).d - value('D_out')) < TOL && shared > TOL
                    [s(k).type, s(k).bearing, s(k).load] = deal('liner_bore', '', '');
                end
            end
        end
    end
end
end

function t = teethOf(part, s, P)
% The teeth of a spline of the joint that drives the propeller shaft, [] for any other surface.
t = [];
if ~isfield(P, 'layout') || ~isfield(P.layout, 'coupling') || strcmp(P.layout.coupling.type, 'none')
    return
end
K = P.layout.coupling;
own = strcmp(s.type, 'spline_seat') && any(strcmp(part.id, {K.part, 'prop_shaft'}));
if strcmp(K.type, 'coupling')
    in = strcmp(s.on, 'spline') && strcmp(P.layout.seats(strcmp({P.layout.seats.part}, part.id)).on, K.part);
else
    in = strcmp(s.on, 'spline') && strcmp(part.id, K.part);
end
if own || in
    t = struct('z', K.z, 'm', K.m, 'crown_R', NaN, 'crown_drop', NaN);
    if own && ~isInner(part, s)
        [t.crown_R, t.crown_drop] = deal(K.crown_R, K.crown_drop);
    end
end
end

function z = splinesUnder(part, P)
% The splined seats of the part this one sits on, rows [z0 z1] along the assembly.
z = zeros(0, 2);
if ~isfield(P, 'layout')
    return
end
on = P.layout.seats(strcmp({P.layout.seats.part}, part.id)).on;
for q = P.parts(strcmp({P.parts.id}, on))
    u = q.surfaces(strcmp({q.surfaces.type}, 'spline_seat'));
    if ~isempty(u)
        z = q.instances(1).t(3) + [vertcat(u.z0), vertcat(u.z1)];
    end
end
end

function level = loadOf(ring, kind, loads)
% The load class of a bearing of the plan of this kind, '' without loads. The design names the
% input shaft 'inp' and the bearings '<shaft>_QJ' and '<shaft>_roller', of the propeller shaft
% also '_in' and '_out'; two rollers that are one part take the larger ratio.
level = '';
if isempty(loads)
    return
end
name = strrep(erase(ring.id, 'brg_'), 'pinion', 'inp');
loads = loads(startsWith(lower({loads.key}), name));
C = NaN;
if strcmp(ring.bearing.source, 'catalog')
    row = gbd.calc.bearing.rowOf(ring.bearing.designation);
    if ~isempty(row)
        C = row.C;
    end
end
PC = NaN;
for b = reshape(loads, 1, [])
    rating = C;
    if isnan(rating)
        rating = b.ref.C_req;
    end
    largest = max(b.ref.P);
    ratio = 0;
    if largest > 0
        ratio = min(largest / rating, 1);
    end
    PC = max(PC, ratio);
end
if ~isnan(PC)
    types = {'ball', 'roller'};
    level = gbd.calc.fits.seat('bore', ring.bearing.d, 'rotating', types{1 + strcmp(kind, 'roller')}, PC).level;
end
end
