function Z = lifeFactor(N, part, steel)
%LIFEFACTOR Life factor of a gear for a number of load cycles at one load.
%   Z = gbd.std.iso6336.lifeFactor(N, part, steel) gives Z_NT (part 'flank') or Y_NT
%   ('root') for N load cycles of the steel 'case' or 'nitrided'
%   (gbd.std.iso6336.lifeCurve), element by element: the static value up to the end of
%   the static range, then straight lines on log-log axes through the points of the table
%   (ISO 6336-2:2019, 5.4.4 and ISO 6336-3:2019, 5.4.4). Beyond 1e10 cycles, where the
%   tables end, the last line goes on (ISO 6336-6:2019, Figure 5: a curve without an
%   endurance limit).

c = gbd.std.iso6336.lifeCurve(part, steel);
Z = c.Z(1) * ones(size(N));
limited = N > c.N(1) & N <= c.N(2);
Z(limited) = (c.N(2) ./ N(limited)).^(1 / c.p(1));
long = N > c.N(2);
Z(long) = (c.N(2) ./ N(long)).^(1 / c.p(2));
end
