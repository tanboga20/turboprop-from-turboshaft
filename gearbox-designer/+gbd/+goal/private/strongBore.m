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
x = byDiameter(in, d, nargin < 6 || own);
S_e = min(0.5 * in.shaft_su, 700) * in.ka * x.k_b * in.ke;
fatigue = in.nf_min * (in.Kf * M{1} ./ S_e + sqrt(3) / 2 * in.Kfs * T / in.shaft_su);
limit = sqrt(M{2}.^2 + 0.75 * (in.K_over * T).^2) / min(in.shaft_sy, in.shaft_su / in.ult_factor);
left = x.d4 - 32 / pi * d .* max(fatigue, limit) * 1e3 * (1 - 1e-9);
b = lim.thin * d;
if nargin < 6 || own
    b = min(b, root(x.D4 - 16e3 * in.K_over * T .* x.shear));
end
b = floor(min(max(b, (j == 0) .* in.shaft_bore .* d), root(left)) + 1e-6);
b(~(left >= 0)) = NaN;
end

function y = root(x)
% The fourth root, 0 where x is negative. A search asks for millions: two square roots are faster than a power.
y = sqrt(sqrt(max(x, 0)));
end

function x = byDiameter(in, d, own)
% What depends on the diameters d [mm] alone, NaN where d is: d4 = d^4, the size factor k_b of the fatigue
% limit and, with own, for the circle D_i below the teeth of the spline and the stress tau allowed there [MPa]
% D4 = D_i^4 and shear = D_i / (pi tau). A search asks for the same few diameters, so they are kept.
persistent known sy                         % a row for each hundredth of a millimetre: d, k_b, d4, D4, shear
if isempty(known) || ~isequal(sy, in.shaft_sy)
    [known, sy] = deal(NaN(3e4, 5), in.shaft_sy);
end
place = round(100 * d) + 1;
place(isnan(d)) = 1;                        % no shaft has the diameter 0: its row stays empty
if ~own || any(place(:) > size(known, 1))
    x = worked(d, sy, own);
    return
end
anew = reshape(known(place), size(d)) ~= d & ~isnan(d);
if any(anew(:))
    e = unique(d(anew));
    at = round(100 * e) + 1;
    y = worked(e, sy, true);
    known(at, :) = [e(:), y.k_b(:), y.d4(:), y.D4(:), y.shear(:)];
    if any(reshape(known(place), size(d)) ~= d & ~isnan(d), 'all')     % two within one hundredth
        x = worked(d, sy, true);
        return
    end
end
n = size(known, 1);
x = struct('k_b', reshape(known(place + n), size(d)), 'd4', reshape(known(place + 2 * n), size(d)), ...
    'D4', reshape(known(place + 3 * n), size(d)), 'shear', reshape(known(place + 4 * n), size(d)));
end

function x = worked(d, sy, own)
% The values of byDiameter, worked out.
x = struct('k_b', 1.51 * d.^(-0.157), 'd4', d.^4, 'D4', NaN(size(d)), 'shear', NaN(size(d)));
small = d <= 51;
x.k_b(small) = 1.24 * d(small).^(-0.107);
if own
    for e = reshape(unique(d(isfinite(d))), 1, [])
        S = gbd.cad.plan.plainSpline(1, e, 0, sy);
        [x.D4(d == e), x.shear(d == e)] = deal(S.D_i^4, S.D_i / (pi * S.tau_all));
    end
end
end
