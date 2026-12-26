function [d, b] = strongBore(in, T, M, d0, j, own)
%STRONGBORE The largest bore a shaft can have at a diameter, for arrays of shafts.
%   [d, b] = strongBore(in, T, M, d0, j)
%   [d, b] = strongBore(in, T, M, d0, j, own)
%
%   The diameter is d = d0 + j steps [mm], d0 the diameter the shaft is built with (size_shaft,
%   bore in.shaft_bore times the diameter), T the torque [N·m] and M the bending moments {M_alt, M_lim}
%   of the fatigue and of the limit load [N·m], or one array, whose limit load is in.K_over times as
%   large; all are arrays that expand against each other, j is a whole number. b is the largest bore
%   [mm] at which the shaft carries both by shaft_check without the stress of the axial force,
%   which only asks for more steel, and at which it keeps its thickness (gbd.size.limits, thin) and the
%   steel below the teeth of its spline (gbd.size.core). own (true) false leaves the spline out. The
%   bore the shaft is built with (j = 0) stays possible, as gbd.size.shafts keeps a shaft that nothing
%   cures.
%   b is NaN where no bore is strong enough or gbd.size.sections would not try the diameter.
%   So b is never smaller than the bore gbd.size.shafts can choose.

lim = gbd.size.limits();
if ~iscell(M)
    M = {M, in.K_over * M};
end
d = d0 + j * in.shaft_step;
d(~(-j <= thinner(d0, in) & j * in.shaft_step <= lim.more & d <= in.shaft_d_max)) = NaN;
k_b = 1.51 * d.^(-0.157);
small = d <= 51;
k_b(small) = 1.24 * d(small).^(-0.107);
S_e = min(0.5 * in.shaft_su, 700) * in.ka * k_b * in.ke;
fatigue = in.nf_min * (in.Kf * M{1} ./ S_e + sqrt(3) / 2 * in.Kfs * T / in.shaft_su);
limit = sqrt(M{2}.^2 + 0.75 * (in.K_over * T).^2) / min(in.shaft_sy, in.shaft_su / in.ult_factor);
left = d.^4 - 32 / pi * d .* max(fatigue, limit) * 1e3 * (1 - 1e-9);
b = lim.thin * d;
if nargin < 6 || own
    [D_i, tau] = teeth(in, d);
    b = min(b, max(D_i.^4 - 16e3 * in.K_over * T .* D_i ./ (pi * tau), 0).^(1 / 4));
end
b = floor(min(max(b, (j == 0) .* in.shaft_bore .* d), max(left, 0).^(1 / 4)) + 1e-6);
b(~(left >= 0)) = NaN;
end

function [D_i, tau] = teeth(in, d)
% The circle below the teeth of the spline of shafts of d [mm] and the stress allowed there [MPa].
persistent known sy
if isempty(known) || ~isequal(sy, in.shaft_sy)
    [known, sy] = deal(NaN(3, 0), in.shaft_sy);
end
[D_i, tau] = deal(NaN(size(d)));
for x = reshape(unique(d(isfinite(d))), 1, [])
    k = find(known(1, :) == x, 1);
    if isempty(k)
        S = gbd.cad.plan.plainSpline(1, x, 0, sy);
        known(:, end + 1) = [x; S.D_i; S.tau_all]; %#ok<AGROW>
        k = size(known, 2);
    end
    [D_i(d == x), tau(d == x)] = deal(known(2, k), known(3, k));
end
end
