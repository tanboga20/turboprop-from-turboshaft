function T = designTeeth(res)
%DESIGNTEETH How hot the teeth of a design get at take-off.
%   T = gbd.calc.thermal.designTeeth(res) is the struct array of the gear pairs of the design res,
%   in the order of its meshes (gbd.arch.parts), with the fields
%     key     the key of the mesh
%     mid     temperature of the teeth, the hotter gear of the pair [°C], best estimate
%     worst   the same with the coefficients that make them hottest [°C]
%     T_in    temperature of the oil at the inlet [°C]
%   They are the numbers of the page of the temperatures for this design (gbd.calc.thermal.compute
%   with the values of gbd.calc.thermal.designSets), at the point take-off. The pages that judge
%   scuffing take them, so all of them start from the same teeth.
%   The temperatures of the last designs are kept, as several pages ask for them. An empty result or
%   a run without a design gives a 0x0 array.

T = struct('key', {}, 'mid', {}, 'worst', {}, 'T_in', {});
A = gbd.arch.parts(res);
if isempty(A.arch) || isempty(A.meshes)
    return
end
res = gbd.calc.shared.oneDesign(res);
k = {res.arch, res.R.best, res.R.in, res.params, gbd.size.oilOf(res), gbd.calc.shared.detailOf(res), gbd.size.linerHeat(res)};
T = gbd.calc.shared.remember('design_teeth', k, @() calculated(res, T));
end

function T = calculated(res, T)
sets = gbd.calc.thermal.designSets(res);
in = gbd.calc.shared.standard('thermal');
for f = fieldnames(sets(1).values).'
    in.(f{1}) = sets(1).values.(f{1});
end
M = gbd.calc.thermal.readTables(in);
op = running(in);
[op.f_T, op.f_n] = deal(in.top_pct / 100, 1);
x = struct('range', true, 'K', struct(), 'fixed', {{}}, 'read', []);
s = gbd.therm.operate('steady', @(op, K) gbd.calc.thermal.network(M, op, K), op, x);
for p = M.pairs
    t = [p.t1, p.t2];
    T(end + 1) = struct('key', p.pair, 'mid', max(s.mid(t)), 'worst', max(s.hi(t)), 'T_in', in.Tin_C); %#ok<AGROW>
end
end
