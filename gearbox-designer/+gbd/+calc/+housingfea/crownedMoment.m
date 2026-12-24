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
lo = -f / 2 - (C > 0) * f.^2 / (16 * max(C, realmin));
hi = w / c + f + 4 * C;
for k = 1:60
    d = (lo + hi) / 2;
    less = part(d, f, C, 0) < w / c;
    lo(less) = d(less);
    hi(~less) = d(~less);
end
d = (lo + hi) / 2;
x = -s .* part(d, f, C, 1) ./ part(d, f, C, 0);
end

function m = part(d, f, C, n)
% The integral of x^n (d - f x - 4 C x²) over the part of the width where the bracket is above zero.
if C > 0
    r = sqrt(max(f.^2 + 16 * C * d, 0));
    from = max((-f - r) / (8 * C), -1 / 2);
    to = min((-f + r) / (8 * C), 1 / 2);
else
    from = repmat(-1 / 2, size(f));
    to = min(max(d ./ max(f, realmin), -1 / 2), 1 / 2);
end
to = max(to, from);
P = @(x) d .* x.^(n + 1) / (n + 1) - f .* x.^(n + 2) / (n + 2) - 4 * C * x.^(n + 3) / (n + 3);
m = P(to) - P(from);
end
