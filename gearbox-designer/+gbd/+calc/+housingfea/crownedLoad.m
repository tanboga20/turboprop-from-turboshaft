function [K, best] = crownedLoad(f, w, c, C)
%CROWNEDLOAD How unevenly a tilted tooth carries its load, with and without a crown.
%   K = gbd.calc.housingfea.crownedLoad(f, w, c, C): f the misalignment over the face width
%   [µm], w the line load [N/mm], c the mesh stiffness c_γβ [N/(mm µm)], C the height by which
%   a symmetric parabolic crown drops at both ends of the teeth [µm]. K is the largest line
%   load over the mean one.
%   [K, best] = gbd.calc.housingfea.crownedLoad(f, w, c): the crown best that gives the least K
%   for this tilt, and that K.
%
%   Along the face width, x from -1/2 to 1/2, the teeth approach by δ, and the load is
%   c (δ - f x - 4 C x²) where that is above zero; δ follows from the mean load. Without a
%   crown this is the relation of ISO 6336-1 Method C from the tilt alone: K = 1 + q for q =
%   c f/(2 w) < 1, else sqrt(4 q). While the whole width carries, the least K is that of the crown
%   sqrt(3)/4 f, and it leaves 1/sqrt(3) of the excess, K - 1 = 0.577 q.

f = abs(f);
if nargin < 4
    if f == 0
        [K, best] = deal(1, 0);
        return
    end
    [best, K] = fminbnd(@(C) peak(f, w, c, C), 0, 3 * f, optimset('TolX', 1e-6 * f));
    return
end
[K, best] = deal(peak(f, w, c, C), C);
end

function K = peak(f, w, c, C)
% The largest line load over the mean one; the load in closed form between the two ends of
% the contact, the approach d by halving.
[lo, hi] = deal(-f^2 / (16 * max(C, 1e-300)), w / c + f + 4 * C);
if C <= 0
    lo = -f / 2;
end
for k = 1:100
    d = (lo + hi) / 2;
    if load(f, c, C, d) < w
        lo = d;
    else
        hi = d;
    end
end
x = -1 / 2;
if C > 0
    x = max(x, -f / (8 * C));
end
K = c * (d - f * x - 4 * C * x^2) / w;
end

function F = load(f, c, C, d)
% The mean over the width of c (d - f x - 4 C x²) where it is above zero.
if C > 0
    D = f^2 + 16 * C * d;
    if D <= 0
        F = 0;
        return
    end
    ends = (-f + [-1 1] * sqrt(D)) / (8 * C);
else
    ends = [-1 / 2, d / f];
    if f == 0
        ends = [-1 / 2, 1 / 2];
        d = max(d, 0);
    end
end
ends = min(max(ends, -1 / 2), 1 / 2);
P = @(x) d * x - f * x.^2 / 2 - 4 * C * x.^3 / 3;
F = max(0, c * diff(P(ends)));
end
