function sets = designSets(res)
%DESIGNSETS The input sets of the oil film page from the meshes of a design.
%   sets = gbd.calc.film.designSets(res) is a struct array with one set per mesh of
%   gbd.arch.parts(res), in its order, each with the fields
%     label_tr, label_en   the label of the mesh
%     values               the inputs of gbd.calc.film.spec the mesh gives: the pair with its
%                          tip diameters as made (gbd.calc.shared.designPlan; the ring's teeth
%                          are shortened), the torque and speed at take-off, K the sharing of
%                          the load between the planets, the oil and Tb_C
%     entry                the trace entry of the values that have one
%   Tb_C is the mean of the oil's temperature at the inlet (gbd.calc.lube) and at the outlet at
%   take-off: the inlet plus all the heat of the losses over the oil's flow. It is what the
%   limits of the index belong to. K_A, K_v and K_Hβ of the strength calculation are left out for
%   the same reason: the survey behind the limits used the transmitted load.
%   Ground flanks of Ra 0.3 µm with tip relief: assumptions of the app, those of its losses and
%   temperatures (gbd.calc.efficiency.designLosses, gbd.calc.thermal.spec).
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
for k = 1:numel(P.meshes)
    m = P.meshes(k);
    type = 'external';
    if m.internal
        type = 'internal';
    end
    v = struct('pair_type', type, 'z1', m.z1, 'z2', m.z2, 'mn_mm', m.mn, 'alphan_deg', m.alpha_n, 'beta_deg', m.beta, ...
        'b_mm', m.b, 'x1', 0, 'x2', 0, 'da1_mm', [], 'da2_mm', tipOf(plan, m), 'film_driver', driverOf(P, m), ...
        'T1_Nm', m.T1, 'n1_rpm', m.n1, 'K', m.f.Kgam, 'film_oil', oil, 'Tb_C', round(T_b, 1), ...
        'Ra_um', 0.3, 'tip_relief', 'yes');
    own = setdiff(fieldnames(v), {'da2_mm', 'film_oil', 'Tb_C', 'film_driver', 'Ra_um', 'tip_relief'}, 'stable');
    sets(k) = struct('label_tr', m.label_tr, 'label_en', m.label_en, 'values', v, ...
        'entry', cell2struct(repmat({m.entry}, numel(own), 1), own, 1));
end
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
