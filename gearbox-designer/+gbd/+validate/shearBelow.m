function q = shearBelow(y, res)
%SHEARBELOW The shear stress below a rolling contact, integrated from the pressure on the surface.
%   q = gbd.validate.shearBelow(y)
%   q = gbd.validate.shearBelow(y, res)
%     y      depths, in half widths of the contact
%     res    the residual stress at each depth along the surface, over the Hertzian stress
%            (compression negative), 0 without it
%   q is the shear stress of all planes over the Hertzian stress: for each plane the largest
%   shear stress while the contact rolls over the place, then the root of the mean square over all
%   planes.
%
%   It is the app's own check of the closed formulas of gbd.calc.film.fracture and shares none
%   of them: a half-space under the elliptical pressure of a line contact without friction, plane
%   strain, Poisson's ratio 0.3 (K. L. Johnson, Contact Mechanics, 2.3), summed over 400 strips.

if nargin < 2
    res = 0 * y;
end
n = 400;
t = ((1:n) - 0.5) / n * pi - pi / 2;
s = sin(t);
w = cos(t).^2.' * pi / n;                           % pressure times width of each strip
x = linspace(-6, 6, 241).';                         % the places of the contact
[up, turn] = ndgrid(((1:20) - 0.5) / 20, ((1:20) - 0.5) / 20 * pi / 2);
across = sqrt(1 - up(:).^2).';                      % the normals of the planes; an eighth of the
N = [across .* cos(turn(:)).'; up(:).'; across .* sin(turn(:)).'];  % sphere stands for all of it
q = zeros(size(y));
for k = 1:numel(y)
    d = x - s;
    r4 = (d.^2 + y(k)^2).^2;
    sx = -2 / pi * y(k) * (d.^2 ./ r4) * w;
    sy = -2 / pi * y(k)^3 * (1 ./ r4) * w;
    xy = -2 / pi * y(k)^2 * (d ./ r4) * w;
    sz = 0.3 * (sx + sy) + res(k);
    sx = sx + res(k);
    T1 = sx * N(1, :) + xy * N(2, :);
    T2 = xy * N(1, :) + sy * N(2, :);
    T3 = sz * N(3, :);
    normal = T1 .* N(1, :) + T2 .* N(2, :) + T3 .* N(3, :);
    q(k) = sqrt(mean(max(T1.^2 + T2.^2 + T3.^2 - normal.^2, [], 1)));
end
end
