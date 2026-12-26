function [d_m, info] = meanDiameter(type, d)
%MEANDIAMETER The mean diameter of a main bearing known by its bore only.
%   [d_m, info] = gbd.calc.efficiency.meanDiameter(type, d) for a bearing part of type
%   'roller' or 'QJ' (gbd.arch.parts) with the bore d [mm] gives d_m = (d + D)/2 [mm] of
%   the row of the catalogue (gbd.calc.bearing.catalog: NU and QJ rows) with the smallest
%   bore that is at least d, the lightest of that bore. info has the fields
%     designation   the row it was read from. The light diameter series 10 is left out: its
%                   ratings are half those of series 2, too small for a main bearing
%     scaled        true when d lies outside the bores of the catalogue: d_m is then d
%                   times the ratio d_m/d of the nearest row, an assumption of the app
%   NaN for a bore that is no positive number.

persistent rows
if isempty(rows)
    rows = gbd.calc.bearing.catalog();
    rows = rows(~startsWith(rows.series, "NU 10"), :);
end
kind = 'cyl_roller';
if strcmp(type, 'QJ')
    kind = 'four_point';
end
info = struct('designation', '', 'scaled', false);
d_m = NaN;
if ~(isscalar(d) && isfinite(d) && d > 0)
    return
end
T = sortrows(rows(rows.type == kind, :), {'d', 'mass'});
info.scaled = d < T.d(1) || d > T.d(end);
if d > T.d(end)
    k = find(T.d == T.d(end), 1);
else
    k = find(T.d >= d, 1);
end
info.designation = char(T.designation(k));
d_m = (T.d(k) + T.D(k)) / 2;
if info.scaled
    d_m = d_m / T.d(k) * d;
end
end
