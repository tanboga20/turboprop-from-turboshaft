function g = margins(f, x)
%MARGINS The distance of natural frequencies from the bands of the excitations.
%   g = margins(f, x) has a row per frequency of the column f [Hz] and a column per
%   excitation of x (excitations): the distance from the nearer edge of its band over that
%   edge, negative inside the band.

lo = [x.lo];
hi = [x.hi];
g = max((lo - f) ./ lo, (f - hi) ./ hi);
end
