function x = crownedMoment(f, w, c, C)
%CROWNEDMOMENT How far the load of a tilted tooth moves from the middle of its face width.
%   x = gbd.calc.housingfea.crownedMoment(f, w, c, C): f an array of misalignments over the face
%   width [µm], w the line load [N/mm], c the mesh stiffness c_γβ [N/(mm µm)], C the height by
%   which a parabolic crown drops at both ends of the teeth [µm]. x is the distance of the
%   resultant force from the middle, in face widths, with the sign of f; at most 1/2.
%   Times the force w b and the width b it is the moment with which the teeth hold against
%   the tilt.
%
%   The load along the width is that of gbd.calc.housingfea.crownedLoad, c (δ - f x - 4 C x²)
%   where it is above zero. While the whole width carries, x = c f/(12 w), whatever the crown.
%   Past that a crowned tooth holds less than a straight one: its contact runs to the end of the
%   teeth without the edge ever taking much load, and x stays below f/(8 C).

s = sign(f);
f = abs(f);
% The line load over c grows with d and ever faster (its slope is the part b of the width that carries), so Newton's
% method comes down to the solution from the side of the full contact, without passing it.
d = w / c + f + 4 * C;
for k = 1:60
    [m, b] = contact(d, f, C);
    down = (m - w / c) ./ b;
    d = d - down;
    if ~any(down > 4 * eps(d + f), 'all')
        break
    end
end
[m, ~, x] = contact(d, f, C);
x = -s .* x ./ m;
end

function [m, b, mx] = contact(d, f, C)
% The integral m of d - f x - 4 C x² over the part of the width where it is above zero, the length b of that part,
% and mx, the integral of x times the same.
if C > 0
    r = sqrt(max(f.^2 + 16 * C * d, 0));
    from = max((-f - r) / (8 * C), -1 / 2);
    to = min((-f + r) / (8 * C), 1 / 2);
else
    from = repmat(-1 / 2, size(f));
    to = min(max(d ./ max(f, realmin), -1 / 2), 1 / 2);
end
to = max(to, from);
b = to - from;
P = @(x) x .* (d - x .* (f / 2 + 4 * C / 3 * x));
m = P(to) - P(from);
if nargout > 2
    P = @(x) x.^2 .* (d / 2 - x .* (f / 3 + C * x));
    mx = P(to) - P(from);
end
end
