function [m, r] = holeCircle(circles)
%HOLECIRCLE The circle on which the middles of a pattern of holes lie.
%   [m, r] = gbd.cad.holeCircle(circles), rows [x y ...]: m = [x y] its middle and r its radius
%   [mm]. Places of the pattern may be left out, so the mean of the holes is not the middle.

p = circles(:, 1:2);
c = mean(p, 1);
q = p - c;
x = [2 * q, ones(size(q, 1), 1)] \ sum(q.^2, 2);           % |q|^2 = 2 q m + r^2 - |m|^2
m = c + x(1:2).';
r = sqrt(x(3) + sum(x(1:2).^2));
end
