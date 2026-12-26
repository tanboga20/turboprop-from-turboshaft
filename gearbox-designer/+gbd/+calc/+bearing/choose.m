function [pick, cands] = choose(v)
%CHOOSE The bearing to take for one bearing of a design.
%   [pick, cands] = gbd.calc.bearing.choose(v): v the values of an input set of
%   gbd.calc.bearing.designSets, the other inputs at their defaults. pick and cands are
%   those of gbd.calc.bearing.select over the bearings of the bore v.d_mm, so the choice is
%   that of the page. For a bearing no load reaches pick.result is 'unloaded': its other
%   fields give the lightest bearing for the bore and the speed alone.

persistent base                             % the sizing of a design asks a hundred times
if isempty(base)
    base = gbd.calc.defaults(gbd.calc.bearing.spec());
end
in = base;
for f = reshape(fieldnames(v), 1, [])
    in.(f{1}) = v.(f{1});
end
F = gbd.calc.bearing.factors();
nu = gbd.calc.bearing.viscosity(in);
t = in.load_spectrum;
pct = str2double(extractAfter(char(in.reliability), 1));
L = struct('spectrum', [t.share_pct / 100, t.Fr_N, t.Fa_N], 'n', in.n_rpm, 'Fr0', in.Fr0_N, 'Fa0', in.Fa0_N, ...
    'kos', in.kos, 'L10req', in.L10req_h, 's0min', in.s0min, 'a1', F.a1.a1(F.a1.reliability_pct == pct), ...
    'ec', NaN, 'nu', nu);
L = gbd.calc.bearing.withSteel(gbd.calc.bearing.withHeat(gbd.calc.bearing.withTilt(L, in), in), in);
req = struct('type', char(in.brg_type), 'd', in.d_mm, 'Dmax', in.Dmax_mm, 'Bmax', in.Bmax_mm, ...
    'cleanliness', char(in.cleanliness), 'DNmax', in.DNmax);
if nargout > 1
    T = gbd.calc.bearing.catalog();
    [cands, ~, pick] = gbd.calc.bearing.select(L, req, T(T.d == in.d_mm, :), F);
else
    pick = gbd.calc.bearing.take(L, req);
end
if all(L.spectrum(L.spectrum(:, 1) > 0, 2:3) == 0, 'all') && ~strcmp(pick.result, 'none')
    pick.result = 'unloaded';
end
end
