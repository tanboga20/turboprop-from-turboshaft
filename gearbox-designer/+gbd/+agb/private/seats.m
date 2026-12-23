function [bore, m2, D, B] = seats(d)
%SEATS The smallest bearing seats of a shaft at least d thick, for arrays of diameters.
%   [bore, m2, D, B] = seats(d): the smallest bore of the catalogue from d [mm] on, the mass
%   of the two lightest deep groove ball bearings from that bore on [kg], and the outer
%   diameter and the width [mm] of the lightest one with that bore. A bearing that carries the
%   loads can be larger; m2 is a lower bound of the mass. NaN above the largest bore.

persistent T
if isempty(T)
    C = gbd.calc.bearing.catalog();
    C = sortrows(C(C.type == "deep_groove", :), {'d', 'mass'});
    [bores, first] = unique(C.d);
    T = [bores, flipud(cummin(flipud(C.mass(first)))), C.D(first), C.B(first)];
end
[bore, m2, D, B] = deal(NaN(size(d)));
for k = 1:numel(d)
    j = find(T(:, 1) >= d(k) - 1e-9, 1);
    if ~isempty(j)
        [bore(k), m2(k), D(k), B(k)] = deal(T(j, 1), 2 * T(j, 2), T(j, 3), T(j, 4));
    end
end
end
