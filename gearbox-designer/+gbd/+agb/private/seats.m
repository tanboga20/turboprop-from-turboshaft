function [bore, m2, D, B] = seats(d, n, nu)
%SEATS The smallest bearing seats of a shaft at least d thick, for arrays of diameters.
%   [bore, m2, D, B] = seats(d): the smallest bore of the catalogue from d [mm] on, the mass
%   of the two lightest deep groove ball bearings from that bore on [kg], and the outer
%   diameter and the width [mm] of the lightest one with that bore. A bearing that carries the
%   loads can be larger; m2 is a lower bound of the mass. NaN above the largest bore.
%   [bore, m2, D, B] = seats(d, n, nu): only bearings whose oil film can be judged at the speeds
%   n [rpm] with an oil of nu [mm²/s] count. ISO 281:2007, 9.3.3.4 gives no life below a
%   viscosity ratio of 0.1, so a slow shaft in thin hot oil needs a bearing of large diameter.

persistent T A
if isempty(T)
    C = gbd.calc.bearing.catalog();
    C = sortrows(C(C.type == "deep_groove", :), {'d', 'mass'});
    [bores, first] = unique(C.d);
    T = [bores, flipud(cummin(flipud(C.mass(first)))), C.D(first), C.B(first)];
    A = [C.d, C.mass, C.D, C.B];
end
[bore, m2, D, B] = deal(NaN(size(d)));
if nargin > 1
    % the viscosity asked for falls with the root of the pitch diameter (d + D)/2
    least = (0.1 / nu * gbd.calc.bearing.ratedViscosity(n, 1)).^2;
    for k = 1:numel(d)
        fit = A(:, 1) >= d(k) - 1e-9 & (A(:, 1) + A(:, 3)) / 2 >= least(k) - 1e-9;
        j = find(fit, 1);
        if ~isempty(j)
            [bore(k), m2(k), D(k), B(k)] = deal(A(j, 1), 2 * min(A(fit, 2)), A(j, 3), A(j, 4));
        end
    end
    return
end
j = sum(T(:, 1).' < d(:) - 1e-9, 2) + 1;    % all at once: the search asks for thousands
in = j <= size(T, 1) & ~isnan(d(:));
j = j(in);
bore(in) = T(j, 1);
m2(in) = 2 * T(j, 2);
D(in) = T(j, 3);
B(in) = T(j, 4);
end
