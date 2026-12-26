function lube = supply(res, in)
%SUPPLY The oil every mesh and bearing of a design asks for, for the layout of the oil system.
%   lube = gbd.cad.oil.supply(res)
%   lube = gbd.cad.oil.supply(res, in)   in: the inputs of the lubrication calculator
%
%   res is a gbd.run result with a design. The heat of the parts comes from the design
%   (gbd.calc.lube.designSets), the rest from in. Without in the calculator runs on its
%   defaults. A heat table of in that is not that of the design is left out: its rows cannot
%   be told to parts. Fields:
%     in, out     inputs and result of gbd.calc.lube.compute
%     assumed     true without in; other_table true for a heat table that was left out
%     items       struct array, a row of the heat table each: part (key of gbd.arch.parts),
%                 kind ('mesh', 'bearing' or 'none'), count (alike feeds), heat_W, need_Lmin
%                 of one feed, d_side [mm] and n_side, the bores and the number of the jets of
%                 one feed, into and out of mesh for a mesh, nom_Lmin, the flow of each of
%                 these jets at the pressure dpjet_kPa, and into, the share into the mesh
%     jet         the oil and the limits the jets were sized with, as gbd.calc.lube.jets takes them
%     n_max       the speed of the fastest shaft [rpm]
%     hollow      whether the input shaft can bear oil holes (gbd.cad.oil.holeStress)
%     rpm         struct: the speed of the carrier of each planetary stage ('stage1', ...)
%     Q_jets, Q_pump, V_d, V_tank, P_pumps   flows [L/min], displacement of the supply pump
%                 [cm³], volume of the tank [L] and power of the pumps [kW]; NaN where the
%                 calculator could not give them
%   Errors: gbd:cad:noDesign without a design, gbd:cad:oilData for an oil or temperature the
%   library of oils has no density for.

[sets, parts] = gbd.calc.lube.designSets(res);
if isempty(sets)
    error('gbd:cad:noDesign', '%s', strjoin(gbd.calc.shared.say('cadplan_no_design'), ' / '));
end
S = gbd.calc.lube.spec();
full = cell2struct({S.inputs.default}, {S.inputs.id}, 2);
own = sets(1).values;
lube = struct('in', full, 'out', [], 'assumed', nargin < 2 || isempty(in), 'other_table', false);
if ~lube.assumed
    for f = reshape(intersect(fieldnames(in), fieldnames(full)), 1, [])
        full.(f{1}) = in.(f{1});
    end
    t = full.lube_heat;
    lube.other_table = ~istable(t) || height(t) ~= height(own.lube_heat) ...
        || ~isequal(t.kind == 5, own.lube_heat.kind == 5) || ~isequal(t.count, own.lube_heat.count);
end
for f = reshape(fieldnames(own), 1, [])
    if lube.assumed || (strcmp(f{1}, 'lube_heat') && lube.other_table)
        full.(f{1}) = own.(f{1});
    end
end
lube.in = full;
lube.out = gbd.calc.lube.compute(full);

KINDS = {'mesh', 'mesh1', 'bearing', 'spline', 'none'};
oil = gbd.calc.shared.oil(char(full.lube_oil), full.Tin_C + full.dT_K / 2);
if ~isfinite(oil.rho)
    error('gbd:cad:oilData', 'No density of the oil "%s" at %.4g °C.', char(full.lube_oil), full.Tin_C + full.dT_K / 2);
end
p = struct('rho', oil.rho, 'cp', oil.cp, 'dT', full.dT_K, 'dp_jet', full.dpjet_kPa, 'Cd', full.Cd_jet, ...
    'd_min', full.dmin_mm, 'd_max', full.dmax_mm, 'into_mesh', full.into_pct / 100, 'Q_min', 0, ...
    'Q_spline', full.Qspl_Lmin);
lube.jet = p;
t = full.lube_heat;
for k = height(t):-1:1
    kind = KINDS{t.kind(k)};
    item = struct('part', parts{k}, 'kind', regexprep(kind, '1$', ''), 'count', t.count(k), ...
        'heat_W', t.heat_W(k), 'need_Lmin', 0, 'd_side', 0, 'n_side', 0, 'nom_Lmin', 0, ...
        'into', p.into_mesh);
    if ~strcmp(kind, 'none') && t.count(k) > 0
        p.Q_min = t.Qmin_Lmin(k);
        if strcmp(kind, 'bearing')
            p.Q_min = max(p.Q_min, full.Qbrg_Lmin);
        end
        J = gbd.calc.lube.jets(t.heat_W(k), t.count(k), kind, p);
        [item.need_Lmin, item.d_side, item.n_side] = deal(J.need / t.count(k), J.d_side, J.n_side);
        item.nom_Lmin = pi / 4 * (J.d_side * 1e-3).^2 * J.v * 6e4;
    end
    lube.items(k) = item;
end

lube.rpm = struct();
D = gbd.arch.parts(res);
lube.n_max = max([D.shafts.n]);
s = D.shafts(strcmp({D.shafts.key}, 'inp'));
lube.hollow = true;
if ~isempty(s)
    lube.hollow = gbd.cad.oil.holeStress(s, gbd.cad.oil.size('bore_holes'), gbd.cad.oil.size('bore_hole_d')).safety >= 1;
end
for s = D.planetary
    lube.rpm.(s.key) = abs(s.ref.n_c);
end
for f = {'Q_jets', 'Q_pump', 'V_d', 'V_tank', 'P_pumps'}
    r = lube.out.rows(strcmp({lube.out.rows.id}, f{1}));
    lube.(f{1}) = NaN;
    if ~isempty(r)
        lube.(f{1}) = r(1).value;
    end
end
end
