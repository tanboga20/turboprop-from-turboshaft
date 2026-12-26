function [seen, own] = review(res, before, progress)
%REVIEW What a finished design shows of the materials of its parts.
%   seen = gbd.mat.review(res) for a gbd.run result with a design has a field for each component of
%   gbd.mat.inputs, a struct with
%     grade         the grades that have the values the app needs (gbd.mat.missing), a cellstr
%     kg            the mass of these parts with each of them, sized for it [kg]
%     T_C, T_hi_C   the warmest of these parts at take-off [°C] (gbd.therm.states): the best estimate, and
%                   with the coefficients that make it warmest. NaN where it cannot be calculated. To the
%                   rollers of the planets SHORT is added, as on the page of the temperatures
%     making_tr/en  what the heat treatment finds against it (gbd.prod.heat, every check but
%                   'process', which the library answers with its treatments), '' for nothing
%     tilt_tr/en    carrier: the pins tilt more than the teeth allow with this alloy, '' where not
%     seat_tr/en    housing: a steel liner of a bearing seat finds no fit in this alloy that holds when hot
%                   and spares the housing when cold (gbd.cad.plan.linerSize), '' where not. The liners are
%                   those of the plan and, once the bearings are settled, those round the bearings of the
%                   catalogue: their outer rings differ, and the full check looks at these
%   seen = gbd.mat.review(res, before): a grade that an earlier design refused stays refused, and
%   the higher temperature stays, so that the choice cannot go round in circles. own is what this design
%   shows by itself, without the earlier ones.
%   struct() for a design without materials of its own (an old project).
%   progress is that of gbd.size.settle: progress('size_grades', n, NaN) is called before each grade,
%   n the number compared so far.
%
%   The masses: carrier, as drawn, with the plates the grade needs (gbd.cad.plan.plates) and the longer
%   pins that go with them. Housing: gbd.mat.housingMass, an estimate. Ring: the mass drawn, times what
%   its teeth need in width with the grade (gbd.mat.ringWidth). The others: the mass drawn, times the
%   mass figure of the grade against that of the grade in use (gbd.mat.massFigure).
%   The tilt of the pins: gbd.mat.carrierTilt. The fatigue of the plates and posts: gbd.mat.carrierFatigue,
%   safe the lowest safety of a grade, NaN where it is not known, safe_bare the one of pin bores that are
%   neither shot peened nor coated, and safe_least the one asked for.

[seen, own] = deal(struct());
if nargin < 2
    before = struct();
end
if nargin < 3 || isempty(progress)
    progress = @(varargin) [];
end
if ~isfield(res, 'R') || ~isfield(res, 'materials') || isempty(fieldnames(res.materials))
    return
end
progress('size_grades', 0, NaN);
P = gbd.calc.shared.designPlan(res);
if isempty(P)
    return
end
if ~isfield(res, 'agb')                 % each grade asks for the same list
    res.parts = gbd.arch.parts(res);
end
T = warmest(res, P);
progress('size_grades', 0, NaN);
liners = linersOf(res, P);
compared = 0;
for p = gbd.mat.inputs()
    if ~isfield(res.materials, p.part)
        continue
    end
    kind = strrep(p.part, 'race', 'bearing');
    parts = P.parts(strcmp({P.parts.kind}, kind));
    if isempty(parts)
        continue
    end
    n = numel(p.grades);
    at = ismember({P.parts.id}, {parts.id});
    x = struct('grade', {p.grades}, 'kg', NaN(1, n), 'T_C', max([NaN, T(1, at)]), 'T_hi_C', max([NaN, T(2, at)]), ...
        'making_tr', {repmat({''}, 1, n)}, 'making_en', {repmat({''}, 1, n)}, ...
        'tilt_tr', {repmat({''}, 1, n)}, 'tilt_en', {repmat({''}, 1, n)}, ...
        'seat_tr', {repmat({''}, 1, n)}, 'seat_en', {repmat({''}, 1, n)}, ...
        'fatigue_tr', {repmat({''}, 1, n)}, 'fatigue_en', {repmat({''}, 1, n)}, 'safe', NaN(1, n), 'safe_bare', NaN(1, n), ...
        'safe_least', NaN);
    used = gbd.mat.of(res.R.in, kind);
    kg = sum([parts.mass_kg] .* [parts.qty]);
    for k = 1:n
        progress('size_grades', compared, NaN);
        compared = compared + 1;
        id = p.grades{k};
        [x.making_tr{k}, x.making_en{k}] = making(parts, id, res);
        switch p.part
            case 'housing'
                x.kg(k) = gbd.mat.housingMass(res, P, id);
                [x.seat_tr{k}, x.seat_en{k}] = seat(liners, id, gbd.size.linerHeat(res));
            case 'carrier'
                x.kg(k) = carriers(P, res.R.in, id);
                [x.tilt_tr{k}, x.tilt_en{k}] = tilt(res, id);
                [x.fatigue_tr{k}, x.fatigue_en{k}, x.safe(k), x.safe_least, x.safe_bare(k)] = fatigue(res, id, P, x.T_hi_C);
            case 'ring'
                x.kg(k) = kg * gbd.mat.ringWidth(res, id);
            otherwise
                x.kg(k) = kg;
                if ~strcmp(id, used)
                    x.kg(k) = kg * ratio(p.part, id, used, res.params);
                end
        end
    end
    own.(p.part) = x;
    if isfield(before, p.part)
        b = before.(p.part);
        [x.T_C, x.T_hi_C] = deal(max(x.T_C, b.T_C), max(x.T_hi_C, b.T_hi_C));
        for f = {'making', 'tilt', 'seat', 'fatigue'}
            for k = find(cellfun(@isempty, x.([f{1} '_tr'])))
                old = find(strcmp(b.grade, x.grade{k}), 1);
                if ~isempty(old)
                    x.([f{1} '_tr']){k} = b.([f{1} '_tr']){old};
                    x.([f{1} '_en']){k} = b.([f{1} '_en']){old};
                    if strcmp(f{1}, 'fatigue') && ~isempty(x.fatigue_tr{k})
                        x.safe(k) = b.safe(old);
                    end
                end
            end
        end
    end
    seen.(p.part) = x;
end
end

function kg = carriers(P, in, id)
% The mass of the planet carriers in the grade id, with the plates they need in it, and what their pins gain
% in length [kg]. Posts, hub and bores stay as they are drawn.
in.mat.carrier = id;
class = id;
if strcmp(gbd.mat.grade(id).family, 'steel')
    class = 'carb_steel';
end
kg = 0;
for p = P.parts(strcmp({P.parts.kind}, 'carrier'))
    at = @(name) p.params(strcmp({p.params.name}, name)).value;
    b = at('plate_gap') - 2 * gbd.cad.rule('planet_side_clearance');
    more = gbd.cad.plan.carrierPlate(gbd.cad.plan.plates(struct('s', struct('b', b, 'dp', 0)), in).s) - at('plate_t');
    area = pi / 4 * (2 * at('plate_d')^2 - at('d_sun_bore')^2 - at('d_hub')^2 - 2 * at('n_pins') * at('d_pin')^2);
    kg = kg + p.qty * (p.volume_mm3 + more * area) * gbd.cad.material(class).rho * p.fill;
    pin = P.parts(strcmp({P.parts.kind}, 'pin') & [P.parts.group] == p.group);
    for q = pin(1:min(end, 1))
        kg = kg + q.qty * 2 * more * q.mass_kg / q.params(strcmp({q.params.name}, 'L')).value;
    end
end
end

function r = ratio(part, id, used, S)
% How much heavier the parts are with id than with the grade used.
r = gbd.mat.massFigure(part, id, S, []) / gbd.mat.massFigure(part, used, S, []);
if ~isfinite(r)
    r = NaN;
end
end

function T = warmest(res, P)
% The temperature of each part of the plan at take-off [°C], a column a part: the best estimate and the
% highest one. NaN where it is not known.
SHORT = 7;                                            % K, gbd.calc.thermal.compute, bearing_temp
T = NaN(2, numel(P.parts));
try
    s = gbd.therm.states(res, struct('plan', P, 'range', true, 'only', {{'takeoff'}}));
catch e
    if ~startsWith(e.identifier, 'gbd:')              % no oil flow, no material: no temperatures
        rethrow(e)
    end
    return
end
for k = 1:numel(s.node)
    at = strcmp({P.parts.id}, regexprep(s.node{k}, '[.@].*$', ''));
    if startsWith(s.node{k}, 'case.')
        at = strcmp({P.parts.kind}, 'housing');
    elseif startsWith(s.node{k}, 'boss_')
        continue                                      % the metal round a bearing: of the housing, see case
    end
    more = SHORT * startsWith(s.node{k}, 'planet_rollers');
    T(:, at) = max(T(:, at), repmat(round([s.mid(k); s.hi(k)] + more), 1, nnz(at)));
end
end

function [tr, en] = tilt(res, id)
% The stage whose pins lean most, against what its teeth stand, where that is too much.
[tr, en] = deal('');
x = gbd.mat.carrierTilt(res, id);
if ~all([x.ok])
    [~, k] = max([x.q] ./ [x.most]);
    t = gbd.calc.shared.say('materials_check_tilt', round(x(k).tilt_um, 1), round(x(k).tilt_um * x(k).most / x(k).q, 1));
    [tr, en] = deal(t{:});
end
end

function [tr, en, safe, least, bare] = fatigue(res, id, P, T)
% The place that tires first, where it does not have the safety asked for, and that safety.
[tr, en] = deal('');
x = gbd.mat.carrierFatigue(res, id, P, T);
[safe, k] = min([x.safety], [], 'includenan');
least = x(k).least;
bare = min([x(strcmp({x.place}, 'bore')).bare], [], 'includenan');
if isnan(safe)
    t = gbd.calc.shared.say('materials_check_fatigue_unknown');
    [tr, en] = deal(t{:});
elseif safe < least
    t = gbd.calc.shared.say(['materials_check_fatigue_' x(k).place], round(safe, 2), least);
    [tr, en] = deal(t{:});
end
end

function liners = linersOf(res, P)
% The liners of the housing: those of the plan P, and those round the bearings of the catalogue.
liners = {};
if isfield(P.layout, 'liners')
    liners = num2cell(reshape(P.layout.liners, 1, []));
end
if isempty(liners) || ~isfield(res.R, 'sized') || ~isfield(res.R.sized, 'running') || isempty(res.R.sized.running)
    return
end
b = gbd.maint.bearings(res);
if ~isempty(b)
    Q = gbd.cad.partPlan(res, struct('sweep', false, 'bearings', rmfield(b, 'own')));
    liners = [num2cell(reshape(Q.layout.liners, 1, [])), liners];
end
end

function [tr, en] = seat(liners, id, heat)
% The largest liner that finds no fit in a housing of the grade id, whose seats get as hot as heat
% (gbd.size.linerHeat).
[tr, en] = deal('');
if isempty(liners)
    return
end
cast = gbd.cad.plan.linerMetal(struct('liner_T', heat), id);
[~, order] = sort(cellfun(@(s) s.D_mm, liners), 'descend');
for k = order
    s = liners{k};
    x = gbd.cad.plan.linerSize(s.D_mm - 2 * s.t_mm, gbd.cad.rule('housing_wall'), [], cast, s.rings_mm);
    if ~x.ok
        t = gbd.calc.shared.say('materials_check_seat', {s.name_tr, s.name_en}, round(s.D_mm));
        [tr, en] = deal(t{:});
        return
    end
end
end

function [tr, en] = making(parts, id, res)
% The first finding of the heat treatment of one of the parts in the grade id.
[tr, en] = deal('');
g = gbd.prod.grade(id);
for p = reshape(parts, 1, [])
    h = gbd.prod.heat(p, g, struct('res', res));
    if isempty(h)
        continue
    end
    bad = h.checks(strcmp({h.checks.state}, 'finding') & ~strcmp({h.checks.id}, 'process'));
    if ~isempty(bad)
        b = bad(1);
        t = gbd.calc.shared.say('materials_check_making_bare', {b.label_tr, b.label_en});
        if isscalar(b.value) && isscalar(b.limit) && ~isnan(b.value + b.limit)
            t = gbd.calc.shared.say('materials_check_making', {b.label_tr, b.label_en}, round(b.value, 2), b.unit, ...
                round(b.limit, 2), b.unit);
        end
        [tr, en] = deal(t{:});
        return
    end
end
end
