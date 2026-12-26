function L = layers(B, turn, first, o)
%LAYERS The flow mesh round a blade on the cylinders it is built of, each rolled out flat.
%   L = gbd.flow.layers(B, turn, first, o) for the blade B (gbd.blade.form, gbd.blade.design)
%   turned by the angle turn [deg]; first the height of the first layer at the blade [m], o the
%   settings (gbd.flow.options). Every layer k stands on the cylinder of the radius .r(k) [m]; a
%   point is the complex number arc + 1i*z [m]: the arc counts in the sense of rotation, z with the
%   air. .W(i, j, k): i round the section (gbd.flow.sectionLoop), j from the blade to the edge of
%   its block; .tip the layer of the blade's tip, .C = W(:, 1, :), .m steps per side of the block.
%
%   The block round the blade is a box: one share of the circumference wide, and as high as the
%   blade advances while it turns that far (within limits), so that its diagonal follows the
%   blade. Next to the blade each line stands square to the one before; the points spread along
%   it once a step is as large as their distance. From there to the box Laplace's equations
%   give the lines (A. M. Winslow, J. Comput. Phys. 1, 1966). The first layer is equally high from
%   the hub to the tip, and above the tip the section goes on with its layers straight outwards, as
%   lines without a wall: cells this thin turn oblique for the solver as soon as they taper.

R = B.D / 2;
r1 = B.r(1);
tip = o.span + 1;
u = gbd.flow.spacing(o.span, 1.2 / o.span, o.tip * R / (R - r1));
v = gbd.flow.spacing(o.above, o.tip / (o.far - 1));
r = [r1 + (R - r1) * u; R + (o.far - 1) * R * v(2:end)]';
K = numel(r);
N = 2 * o.side + 2 * o.edge;
m = N / 4;
at = @(f) interp1(B.r, B.(f), min(r, B.r(end)), 'pchip');
c = at('c');
tc = at('tc');
cld = at('cld');
beta = (at('beta') + turn) * pi / 180;
p = 2 * pi * r / B.blades;                          % one blade's share of the circumference

% half the height of the block
low = max(0.25 * p, 0.8 * c .* sin(beta) + 0.03 * R);
h = min(max(p / 2 .* tan(min(max(beta, 0.05), 1.45)), low), max(0.6 * p, low));
room = 0.5 * (min(o.front, o.back) - 1) * R;         % the ends of the space need cells before them
h(tip:end) = max(h(tip), min(h(tip) * r(tip:end) / R, room));
h = smooth(r, h, 0.06 * R, R);

% the sections; upper side against the air and against the rotation
C = zeros(N, K);
d = 0.5 * c;                                        % where the layers square to the blade end
for k = 1:tip
    Q = gbd.flow.sectionLoop(B.family, tc(k), cld(k), o.side, o.edge);
    C(:, k) = -c(k) * (Q(:, 1) + 1i * Q(:, 2)) * exp(-1i * beta(k));
end
up = tip + 1:K;
C(:, up) = gbd.flow.outwards(C(:, tip), R, r(up));
d(up) = d(tip);
gap = min(p / 2 - max(abs(real(C))), h - max(abs(imag(C))));
d = min(smooth(r, min(d, 0.45 * gap), 0.06 * R, R), 0.7 * gap);
d(up) = d(tip);
if any(gap <= 0)
    error('gbd:flow:room', 'The blades leave no room between them at %.3f m.', r(find(gap <= 0, 1)));
end

D = d .* gbd.flow.spacing(o.wall, first ./ d);
next = @(A) A([2:end, 1], :);
prev = @(A) A([end, 1:end - 1], :);
W = zeros(N, o.wall + o.outer + 1, K);
W(:, 1, :) = C;
A = C;
for j = 1:o.wall
    dj = D(j + 1, :) - D(j, :);
    a = next(A) - A;
    b = prev(a);
    t = a ./ abs(a) + b ./ abs(b);
    bend = sqrt(max((1 + real(a .* conj(b)) ./ abs(a .* b)) / 2, 0.25));
    A = A - 1i * t ./ abs(t) .* dj ./ bend;
    for q = 1:3
        a = next(A) - A;
        b = prev(a);
        la = abs(a);
        lb = abs(b);
        e = 0.25 * min(1, dj ./ min(la, lb)) .* (la - lb);
        A = A + e .* (a ./ la .* (e > 0) + b ./ lb .* (e <= 0));
    end
    W(:, j + 1, :) = A;
end
W(:, 1:o.wall + 1, up) = gbd.flow.outwards(W(:, 1:o.wall + 1, tip), R, r(up));
A = W(:, o.wall + 1, :);

% from the last of them to the box, whose corners face the tail, the upper side, the nose and
% the lower side
t = (0:m - 1)' / m;
box = [-1 + 1i * (1 - 2 * t); -1 + 2 * t - 1i; 1 + 1i * (2 * t - 1); 1 - 2 * t + 1i];
box = real(box) .* p / 2 + 1i * imag(box) .* h;
n = 2 * o.outer;                                    % finer than the mesh: a steep blade folds a coarse one
x = linspace(0, 1, n + 1);
X = A .* (1 - x) + reshape(box, N, 1, K) .* x;
for q = 1:round(400 * max(1, o.fine^2))
    X = laplace(X);
end
l = [zeros(N, 1, K), cumsum(abs(diff(X, 1, 2)), 2)];
l = reshape(permute(l, [2 1 3]), n + 1, []);        % length along each line, one column each
Xl = reshape(permute(X, [2 1 3]), n + 1, []);
full = l(end, :);
last = reshape(repmat(1.15 * (D(end, :) - D(end - 1, :)), N, 1), 1, []);
g = full .* gbd.flow.spacing(o.outer, last ./ full);
Y = zeros(o.outer + 1, size(l, 2));
for i = 1:size(l, 2)
    Y(:, i) = interp1(l(:, i), Xl(:, i), min(g(:, i), full(i)));
end
W(:, o.wall + 1:end, :) = permute(reshape(Y, [], N, K), [2 1 3]);
L = struct('r', r, 'tip', tip, 'W', W, 'C', C, 'm', m, 'h', h, 'p', p, 'c', c, 'beta', beta, 'd', d, 'first', first);
end

function X = laplace(X)
% one step towards lines that solve Laplace's equations; both ends stand
E = X([2:end, 1], :, :);
V = X([end, 1:end - 1], :, :);
a = E - V;
xi = a(:, 2:end - 1, :) / 2;
eta = (X(:, 3:end, :) - X(:, 1:end - 2, :)) / 2;
al = abs(eta).^2;
ga = abs(xi).^2;
be = real(xi .* conj(eta));
X(:, 2:end - 1, :) = (al .* (E(:, 2:end - 1, :) + V(:, 2:end - 1, :)) + ...
    ga .* (X(:, 3:end, :) + X(:, 1:end - 2, :)) - be / 2 .* (a(:, 3:end, :) - a(:, 1:end - 2, :))) ./ ...
    (2 * (al + ga) + realmin);
end

function f = smooth(r, f, width, R)
% mean of the logarithm over the neighbourhood, wider far above the tip
w = exp(-0.5 * ((r' - r) ./ max(width, 0.3 * (r' - R))).^2) .* gradient(r);
f = exp(w * log(f') ./ sum(w, 2))';
end
