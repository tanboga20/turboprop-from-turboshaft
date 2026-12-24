function sets = designSets(res, which)
%DESIGNSETS The input sets of the shaft-hub calculator from the joints of a design.
%   sets = gbd.calc.shafthub.designSets(res) is a struct array with the places where a shaft
%   of the design passes its torque to another part, from the CAD part plan
%   (gbd.calc.shared.designPlan), in the order of its parts and along each shaft:
%     a spline of the plan (surface spline_seat): the sun or the carrier that sits on it, or
%     the coupling outside the gearbox when nothing does; one set, a spline
%     a plain seat of a gear (surface seat): the plan centres the gear with a transition fit,
%     which carries no torque; two sets, with a key and with a spline in its place
%   A gear cut on its shaft and the press fits of pins and ring gears, which pass no torque of
%   a shaft, have no set. Each set has the fields
%     label_tr, label_en   the shaft, what sits on it and the kind of joint
%     values               the inputs of gbd.calc.shafthub.spec: joint; T_Nm, the torque of
%                          the shaft at the limit load (gbd.arch.parts, T_lim); the length
%                          both parts share; the yield strength of the shaft steel; for a
%                          spline the bore of the shaft, a module and the most teeth whose
%                          major diameter m (z + 1) stays within the shaft, and the outer
%                          diameter of the hub of a carrier or of the coupling; for a key the
%                          diameter of the shaft and the whole millimetres of the length
%     entry                the trace entry of each value the trace holds, by input id
%   A crowned spline of the plan (gbd.cad.plan.crownedSpline) has its module and teeth. The
%   other splines have none in the design. Assumption of the app: the largest of the ISO 4156-1 series up
%   to 2 mm, the default of the page, that gives at least 25 teeth. The flank pressure hardly
%   depends on it, and deep teeth weaken a thin hollow shaft. An empty result or a run without a
%   design gives a 0x0 array with these fields.
%   gbd.calc.shafthub.designSets(res, 'all') has those of the accessory gearbox (res.agb) behind them.

sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
Q = gbd.calc.shared.designPlan(res);
if isempty(Q)
    return
end
all = gbd.arch.parts(res).shafts;
for p = Q.parts
    % the shaft of the design this part is made on: 'L.mid.sh.d_o'
    from = regexp(p.params(strcmp({p.params.name}, 'd_o')).source, '^L\.(\w+)\.sh\.', 'tokens', 'once');
    if isempty(from)
        continue
    end
    shaft = all(strcmp({all.key}, from{1}));
    seats = p.surfaces(ismember({p.surfaces.type}, {'spline_seat', 'seat'}));
    [~, i] = sort([seats.z0]);
    for s = seats(i)
        if strcmp(p.id, 'coupling') && strcmp(s.id, 'spline_2')
            continue                                 % the mouth over the propeller shaft: that joint is the shaft's
        end
        [hub, L, Dh] = hubOn(Q, p, s);
        kinds = {'spline'};
        if strcmp(s.type, 'seat')
            kinds = {'key', 'spline'};
        end
        for kind = kinds
            sets(end + 1) = setOf(kind{1}, shaft, hub, L, Dh, p.params); %#ok<AGROW>
        end
    end
end
if nargin > 1 && strcmp(which, 'all')
    sets = [sets, gbd.agb.jointSets(res, 'splines')];
end
end

function [name, L, Dh] = hubOn(Q, p, s)
% The part that sits on the seat s of the part p, its name as {tr, en}, and the length they
% share; the outside coupling and the length of the seat when no part does. Dh is the outer
% diameter of the hub of a carrier or of the mouth of the coupling, 0 for any other part.
name = gbd.calc.shared.say('shafthub_set_coupling');
L = s.z1 - s.z0;
Dh = 0;
z = p.instances(1).t(3) + [s.z0, s.z1];
for q = Q.parts(ismember({Q.parts.id}, {Q.layout.seats(strcmp({Q.layout.seats.on}, p.id)).part}))
    b = q.surfaces(ismember({q.surfaces.type}, {'gear_bore', 'seat', 'spline_seat'}));
    for b = reshape(b, 1, [])
        shared = min(z(2), q.instances(1).t(3) + b.z1) - max(z(1), q.instances(1).t(3) + b.z0);
        if shared >= (b.z1 - b.z0) / 2
            name = {q.name_tr, q.name_en};
            L = shared;
            Dh = [0, q.params(ismember({q.params.name}, {'hub_d_out', 'D_mouth'})).value];
            Dh = Dh(end);
            return
        end
    end
end
end

function s = setOf(kind, shaft, hub, L, Dh, params)
% The set of one joint.
v = struct('joint', kind, 'T_Nm', shaft.T_lim, 'Re_MPa', shaft.in.shaft_sy);
if strcmp(kind, 'key')
    [v.dk_mm, v.lk_mm] = deal(shaft.d_o, floor(L));
else
    S = gbd.cad.plan.plainSpline(shaft.T_lim, shaft.d_o, shaft.d_i, shaft.in.shaft_sy, L);
    [v.m_mm, v.z, v.Ls_mm, v.dis_mm, v.Dh_mm] = deal(S.m, S.z, L, shaft.d_i, Dh);
    planned = @(name) [params(strcmp({params.name}, name)).value];
    if ~isempty(planned('spline_m'))                 % a crowned spline has its teeth in the plan
        [v.m_mm, v.z] = deal(planned('spline_m'), planned('spline_z'));
    end
end
label = gbd.calc.shared.say(['shafthub_set_' kind], {shaft.label_tr, shaft.label_en}, hub);
traced = intersect(fieldnames(v), {'T_Nm', 'Re_MPa', 'dis_mm', 'dk_mm'});
s = struct('label_tr', label{1}, 'label_en', label{2}, 'values', v, ...
    'entry', cell2struct(repmat({shaft.entry}, numel(traced), 1), traced, 1));
end
