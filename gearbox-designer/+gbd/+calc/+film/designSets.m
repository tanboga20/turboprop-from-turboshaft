function sets = designSets(res)
%DESIGNSETS The input sets of the oil film page from the meshes of a design.
%   sets = gbd.calc.film.designSets(res) is a struct array with one set per mesh of
%   gbd.arch.parts(res), in its order, each with the fields
%     label_tr, label_en   the label of the mesh
%     values               the inputs of gbd.calc.film.spec the mesh gives: the pair with its
%                          tip diameters as made (gbd.calc.shared.designPlan; the ring's teeth
%                          are shortened), the torque and speed at take-off, K the sharing of
%                          the load between the planets, the oil and Tb_C, and the temperatures
%                          of the teeth at take-off (gbd.calc.thermal.designTeeth)
%     entry                the trace entry of the values that have one
%   Tb_C is the mean of the oil's temperature at the inlet (gbd.calc.lube) and at the outlet at
%   take-off: the inlet plus all the heat of the losses over the oil's flow. K_A, K_v and K_Hβ of
%   the strength calculation are left out: the scuffing temperatures come from tests in which the
%   load was the transmitted one.
%   Ground flanks of Ra 0.3 µm with tip relief: assumptions of the app, those of its losses and
%   temperatures (gbd.calc.efficiency.designLosses, gbd.calc.thermal.spec).
%   K_rest, the product K_A K_v K_Halpha K_Hbeta of the strength calculation, and the hardened
%   layer are for the tooth flank fracture and the micropitting. The layer is that of the
%   production page (gbd.prod.heat) for the default grade of the gears, of the two gears the
%   thinner and the softer one. mp_class stays at its default: the app knows no published
%   micropitting test of its aircraft oils.
%   Gear 1 is the smaller gear. The sun drives the planets and the planets push the ring, so the
%   planet drives where it meets the ring and is driven where it meets the sun.
%   An empty result, a run without a design or a design without meshes gives a 0x0 array with
%   these fields.

P = gbd.arch.parts(res);
sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
if isempty(P.meshes)
    return
end
[T_b, oil] = gbd.calc.film.oilMean(res);
plan = gbd.calc.shared.designPlan(res);
teeth = gbd.calc.thermal.designTeeth(res);
Ra = 0.3;
own = gbd.size.oilOf(res);
if ~isnan(own.Ra_um)                        % smoother, so that the teeth do not scuff
    Ra = own.Ra_um;
end
for k = 1:numel(P.meshes)
    m = P.meshes(k);
    type = 'external';
    if m.internal
        type = 'internal';
    end
    v = struct('pair_type', type, 'z1', m.z1, 'z2', m.z2, 'mn_mm', m.mn, 'alphan_deg', m.alpha_n, 'beta_deg', m.beta, ...
        'b_mm', m.b, 'x1', 0, 'x2', 0, 'da1_mm', [], 'da2_mm', tipOf(plan, m), 'film_driver', driverOf(P, m), ...
        'T1_Nm', m.T1, 'n1_rpm', m.n1, 'K', m.f.Kgam, 'film_oil', oil, 'Tb_C', round(T_b, 1), ...
        'Tteeth_C', round(teeth(k).mid, 1), 'Tteeth_max_C', round(teeth(k).worst, 1), 'Ra_um', Ra, 'tip_relief', 'yes', ...
        'K_rest', m.f.KA * m.f.Kv * m.f.KHa * m.f.KHb);
    if ~m.internal
        v = layer(v, res, plan, m);
    end
    own = setdiff(fieldnames(v), {'da2_mm', 'film_oil', 'Tb_C', 'Tteeth_C', 'Tteeth_max_C', 'film_driver', 'Ra_um', 'tip_relief'}, 'stable');
    sets(k) = struct('label_tr', m.label_tr, 'label_en', m.label_en, 'values', v, ...
        'entry', cell2struct(repmat({m.entry}, numel(own), 1), own, 1));
end
end

function v = layer(v, res, plan, m)
% The hardened layer of the two gears of an external mesh, the weaker of each value.
v.film_case = 'carburized';
all = zeros(0, 3);
for p = reshape(plan.parts, 1, [])
    g = p.gear;
    if isempty(g) || g.internal || ~ismember(g.z, [m.z1, m.z2]) || abs(g.mn - m.mn) > 1e-9 || abs(g.b - m.b) > 1e-6
        continue
    end
    h = gbd.prod.heat(p, gbd.prod.grade(gbd.prod.defaultGrade(p)), struct('res', res));
    if ~strcmp(h.process, 'carburize')
        v.film_case = 'other';
        return
    end
    all(end + 1, :) = [h.depth_lo, gbd.prod.hrcToHv(min(h.case_HRC)), gbd.prod.hrcToHv(min(h.core_HRC))]; %#ok<AGROW>
end
low = min(all, [], 1);
[v.CHD_mm, v.HV_surface, v.HV_core] = deal(low(1), low(2), low(3));
end

function d = driverOf(P, m)
% The gear that drives: gear 2 only where a planet is the smaller gear of a sun mesh.
d = 'gear1';
s = P.planetary(strcmp({P.planetary.key}, extractBefore([m.key '_'], '_')));
if strcmp(m.tag, 'sp') && ~isempty(s) && s(1).zs > s(1).zp
    d = 'gear2';
end
end

function da = tipOf(plan, m)
% The tip diameter of the ring as it is made; [] for the standard tooth.
da = [];
if ~m.internal || isempty(plan)
    return
end
for p = plan.parts(strcmp({plan.parts.kind}, 'ring'))
    if p.gear.z == m.z2 && abs(p.gear.mn - m.mn) < 1e-9
        da = p.gear.da;
    end
end
end
