function [Q, tail] = sectionLoop(family, tc, cld, n, m)
%SECTIONLOOP The points round a blade section, spaced for a flow mesh; chord 1.
%   [Q, tail] = gbd.flow.sectionLoop(family, tc, cld, n, m): 2n + 2m points, one row [x y] each,
%   closed, from the middle of the tail over the upper side to the nose and back along the lower
%   side: n steps along each side, m round the nose and m round the tail, close together there.
%   Origin in the centroid of the section, x from the nose to the tail, y up.
%   The outline is gbd.blade.outline. A mesh needs a tail with a thickness: the section ends
%   where it is 0.4 % of the chord thick, or at its own thicker end, and is rounded there
%   (assumption). tail: the chord that is left, 1 or a little less.

[x, y, G] = gbd.blade.outline(family, tc, cld);
half = (numel(x) + 1) / 2;
P = [x, y];
s = arc(P);
q = 1 - cos(linspace(0, pi / 2, 401)');             % close together at the nose
fine = @(to) flipud(interp1(s, P, s(half) + (to - s(half)) * q, 'spline'));
U = fine(s(1));                                     % tail to nose
L = fine(s(end));
[xs, i] = unique(L(:, 1));
t = U(:, 2) - interp1(xs, L(i, 2), U(:, 1), 'linear', 'extrap');
in = find(U(:, 1) < 0.5 | t >= 0.004 & U(:, 1) <= xs(end), 1);   % the first point that stays
tail = min(U(in, 1), 1);
U = U(in:end, :);
L = [tail, interp1(xs, L(i, 2), tail, 'linear', 'extrap'); L(L(:, 1) < tail - 1e-6, :)];

% the tail: a cubic, tangent to both sides
a = U(1, :);
b = L(1, :);
ua = unit(a - U(4, :));
ub = unit(b - L(4, :));
q = linspace(0, 1, 161)';
g = norm(a - b);
cap = a .* (1 + 2 * q) .* (1 - q).^2 + b .* q.^2 .* (3 - 2 * q) + ...
    1.6 * g * (ua .* q .* (1 - q).^2 + ub .* q.^2 .* (1 - q));
capLength = arc(cap(81:end, :));
if strcmp(family, 'clarky')                         % radius of the nose over the chord
    nose = min(1.3 * tc^2, 0.45 * tc);
else
    nose = min(0.49 * tc^2, 0.45 * tc);
end
up = spaced([cap(81:-1:1, :); U(2:end, :)], capLength(end), nose, n, m);
low = spaced([cap(81:end, :); L(2:end, :)], capLength(end), nose, n, m);
Q = [up; flipud(low(2:end - 1, :))] - [G.xc, G.yc];
end

function Q = spaced(P, tail, nose, n, m)
% one side from the middle of the tail to the middle of the nose
s = arc(P);
S = s(end);
nose = min(0.45 * pi * nose, 0.12 * S);
mid = S - tail - nose;
q = [linspace(0, tail, m / 2 + 1)'
    tail + mid * tail2nose(gbd.flow.spacing(n, 2 * tail / m / mid, 2 * nose / m / mid))
    linspace(S - nose, S, m / 2 + 1)'];
[s, i] = unique(s);
Q = interp1(s, P(i, :), q);
end

function u = tail2nose(u)
u = u(2:end - 1);                                   % its two ends stand in the arcs already
end

function s = arc(P)
s = [0; cumsum(sqrt(sum(diff(P).^2, 2)))];
end

function v = unit(v)
v = v / norm(v);
end
