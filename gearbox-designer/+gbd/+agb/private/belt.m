function [A, P] = belt(h)
%BELT Area and outline of the convex shapes with the support values h.
%   [A, P] = belt(h): h is NxM, row k the support values h_j = max(c_i · n_j + R_i) of a set of
%   circles in the M directions n_j at the angles 2 pi (j - 1)/M. A [mm²] and P [mm] are those
%   of the polygon with these sides, which encloses the outline: too large by pi²/(3 M²).

M = size(h, 2);
d = 2 * pi / M;
side = (circshift(h, 1, 2) + circshift(h, -1, 2) - 2 * h * cos(d)) / sin(d);
A = sum(h .* side, 2) / 2;
P = sum(side, 2);
end
