function [h, inTable] = filmLimit(D, U)
%FILMLIMIT The smallest permissible oil film of a plain journal bearing.
%   [h, inTable] = gbd.calc.plainbearing.filmLimit(D, U) reads h [µm] for the diameter D
%   [mm] and the sliding speed U [m/s] from the table of gbd.calc.plainbearing.limits
%   (ISO 7902-3:1998, Table 1). Beyond the diameters of the table, 24 < D <= 2500 mm, h is
%   that of the nearest row and inTable is false. NaN for a D or U that is NaN.

persistent T
if isempty(T)
    T = gbd.calc.plainbearing.limits().h_lim;
end
inTable = D > T.D(1) && D <= T.D(end);
if isnan(D) || isnan(U)
    h = NaN;
    return
end
i = min(max(sum(D > T.D), 1), size(T.um, 1));
j = max(sum(U > T.U), 1);
h = T.um(i, j);
end
