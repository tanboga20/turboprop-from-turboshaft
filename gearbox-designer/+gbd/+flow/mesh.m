function G = mesh(B, turn, first, o)
%MESH The flow space of one blade as a mesh of blocks: hexahedra only.
%   G = gbd.flow.mesh(B, turn, first, o), arguments as gbd.flow.layers. The space is one blade's
%   share of a ring round the propeller axis (z, with the air): inside a smooth cylinder with the
%   radius of the blade's first station, outside a cylinder at o.far radii. Lengths in m.
%   Two zones: the inner one turns with the blade; the outer one stands still, because Fluent
%   takes the Mach number at its edge in the frame of the cells there (seen in a trial: with one
%   turning zone the far air turned too). Between them a surface of revolution, as the Fluent
%   User's Guide asks for, "Flow in Multiple Moving Reference Frames": the first cylinder of nodes
%   from o.turn radii on, and a plane one radius from either end.
%     .X  nodes, one row [x y z] each
%     .H  cells, one row of 8 nodes each; the first .turning of them turn with the blade
%     .inner  faces between two cells: 4 nodes, cell, cell; the nodes turn right-handed round the
%             direction from the first cell to the second
%     .zones  struct array of the outer faces: .name, .kind (Fluent's word), .code (its number in a
%             mesh file), .F: 4 nodes and the cell; the nodes turn round the direction outwards
%     .cells .nodes  their numbers; .volume the smallest cell [m³]; .orth the smallest orthogonal
%             quality (Fluent's definition: 1 is square, 0 is flat), .worst its cell; .L the layers

L = gbd.flow.layers(B, turn, first, o);
R = B.D / 2;
r = L.r;
K = numel(r);
[N, M, ~] = size(L.W);
m = L.m;
count = 0;
P = {};
H = {};
T = {};

r3 = @(q) reshape(q, 1, 1, []);
IO = put(L.W, r3(r));
hexa(permute(IO([1:N, 1], :, :), [2 1 3]), 1, 0);

% before and behind the propeller; the first step as long as the last one round the blade
near = squeeze(mean(abs(L.W(:, end, :) - L.W(:, end - 1, :)), 1))';
w = exp(-0.5 * ((r' - r) ./ max(0.1 * R, 0.3 * (r' - R))).^2) .* gradient(r);
near = exp(w * log(near') ./ sum(w, 2))';
ends = [o.front, o.back] * R;
steps = [o.up, o.down];
rows = {m + 1:2 * m + 1, [3 * m + 1:N, 1]};
for side = 1:2
    at = rows{side};
    long = ends(side) - R - L.h;                    % and one step more, as long as the radius
    q = (2 * side - 3) * [long .* gbd.flow.spacing(steps(side), near ./ long); long + R];
    S = L.W(at, end, :) + 1i * reshape(q(2:end, :), 1, [], K);
    hexa(permute(cat(2, IO(at, end, :), put(S, r3(r))), [2 1 3]), 1 + side, 0);
end

% above the tip: a ring inside the section's line, and a core in it, both straight outwards
up = L.tip:K;
C = L.C(:, L.tip);
back = [1, N:-1:2];
In = (C + C(back, :)) / 2;
In = In + 0.5 * (C - In);
e = o.edge / 2;
upper = e + 1:e + o.side + 1;
t = (0:o.edge) / o.edge;
core = In(upper) .* (1 - t) + In(back(upper)) .* t;
n1 = o.side + 1;
n2 = o.edge + 1;
J = zeros(1, N);                                    % the core's outer nodes, one for each point of the line
J(upper) = 1:n1;
J(back(upper)) = (1:n1) + n1 * (n2 - 1);
J(e + o.side + (1:n2)) = n1 * (1:n2);
J([N - e + 1:N, 1:e + 1]) = 1 + n1 * (n2 - 1:-1:0);
line = reshape(core(J), 1, []);
wall = reshape(C, 1, []);
q = gbd.flow.spacing(o.ring, 1.5 * L.first ./ abs(line - wall));
ring = (wall + (line - wall) .* q(2:end - 1, :)).';
IC = put(gbd.flow.outwards(core, R, r(up)), r3(r(up)));
IR = put(gbd.flow.outwards(ring, R, r(up)), r3(r(up)));
flat = reshape(IC, n1 * n2, 1, []);
A = cat(2, IO(:, 1, up), IR, flat(J, 1, :));
hexa(A([1:N, 1], :, :), 4, L.tip - 1);
hexa(IC, 5, L.tip - 1);

G.X = vertcat(P{:});
G.H = vertcat(H{:});
T = vertcat(T{:});
still = T(:, 2) >= find(r >= o.turn * R, 1) | T(:, 1) == 2 & T(:, 3) > o.up | T(:, 1) == 3 & T(:, 3) > o.down;
[still, i] = sort(still);
G.H = G.H(i, :);
T = T(i, :);
G.turning = sum(~still);
G.nodes = size(G.X, 1);
G.cells = size(G.H, 1);
[G.inner, F, own, of] = faces(G);
G.zones = outer(F, T(own, :), of, own, still(own), m, K - 1, L.tip);
[G.volume, G.orth, G.worst] = quality(G);
G.L = L;

    function I = put(W, rr)                         % nodes of an array of plane points
        I = count + reshape(1:numel(W), size(W, 1), size(W, 2), []);
        a = real(W) ./ rr;
        rr = rr + 0 * a;
        z = imag(W);
        P{end + 1} = [rr(:) .* cos(a(:)), rr(:) .* sin(a(:)), z(:)];
        count = count + numel(W);
    end
    function hexa(I, block, below)                  % cells of an array (a, b, radius), right-handed
        [a, b, k] = ndgrid(1:size(I, 1) - 1, 1:size(I, 2) - 1, 1:size(I, 3) - 1);
        s = size(I);
        i = sub2ind(s, a(:), b(:), k(:));
        c = [i, i + 1, i + 1 + s(1), i + s(1)];
        H{end + 1} = reshape(I([c, c + s(1) * s(2)]), [], 8);
        T{end + 1} = [block + 0 * a(:), k(:) + below, a(:), b(:)];
    end
end

function [inner, F, own, of] = faces(G)
% faces of two cells, and those of one: nodes, cell, which side of the cell
side = [1 4 3 2; 5 6 7 8; 1 2 6 5; 4 8 7 3; 1 5 8 4; 2 3 7 6];
n = G.cells;
Q = zeros(6 * n, 4);
for s = 1:6
    Q((s - 1) * n + (1:n), :) = G.H(:, side(s, :));
end
[low, i] = min(Q, [], 2);
j = mod(i + 1, 4) + 1;
[key, k] = sort(low * G.nodes + Q((1:6 * n)' + (j - 1) * 6 * n));    % smallest node and the one across
two = find(key(1:end - 1) == key(2:end));
a = k(two);
b = k(two + 1);
cell_ = @(q) mod(q - 1, n) + 1;
inner = [Q(a, :), cell_(a), cell_(b)];
k([two; two + 1]) = [];
F = Q(k, :);
own = cell_(k);
of = ceil(k / n);
end

function Z = outer(F, T, of, own, still, m, top, tip)
% the outer faces by the block, layer and place of their cell
[block, k, b] = deal(T(:, 1), T(:, 2), T(:, 4));
box = block == 1 & of == 6;
up = block == 2;
down = block == 3;
a = box & b <= m | up & of == 3 | down & of == 4;
c = box & b > 2 * m & b <= 3 * m | up & of == 4 | down & of == 3;
hub = of == 1 & k == 1;
in = {
    'blade',  'wall',               3, block == 1 & of == 5 | block >= 4 & of == 1 & k == tip
    'hub',    'wall',               3, hub & ~still
    'hub-outer', 'wall',            3, hub & still
    'far',    'pressure-far-field', 9, of == 2 & k == top
    'inlet',  'pressure-far-field', 9, up & of == 6
    'outlet', 'pressure-outlet',    5, down & of == 6
    'side-a', 'wall',               3, a & ~still
    'side-b', 'wall',               3, c & ~still
    'side-c', 'wall',               3, a & still
    'side-d', 'wall',               3, c & still
    };
used = sum([in{:, 4}], 2);
if any(used ~= 1)
    error('gbd:flow:zones', '%d outer faces without one name.', sum(used ~= 1));
end
for i = size(in, 1):-1:1
    Z(i) = struct('name', in{i, 1}, 'kind', in{i, 2}, 'code', in{i, 3}, 'F', [F(in{i, 4}, :), own(in{i, 4})]);
end
end

function [v, q, of] = quality(G)
% The smallest volume, and the smallest orthogonal quality as Fluent forms it: the smallest cosine
% between a face's normal and the lines from the cell's centre of mass to the face's one and to
% that of the next cell. A face is four triangles round its middle, a cell the pyramids over them.
F = vertcat(G.zones.F);
F = [G.inner; F, zeros(size(F, 1), 1)];
x = @(i) G.X(F(:, i), :);
m = (x(1) + x(2) + x(3) + x(4)) / 4;
[S, C, w] = deal(0);
for i = 1:4
    [a, b] = deal(x(i), x(mod(i, 4) + 1));
    s = cross(a - m, b - m, 2) / 2;
    l = vecnorm(s, 2, 2);
    [S, C, w] = deal(S + s, C + l .* (a + b + m) / 3, w + l);
end
C = C ./ w;
mid = squeeze(mean(reshape(G.X(G.H', :), 8, [], 3), 1));
n = G.cells;
vol = zeros(n, 1);
M = zeros(n, 3);
for side = [5 6; 1 -1]
    on = F(:, side(1)) > 0;
    k = F(on, side(1));
    part = side(2) * sum((C(on, :) - mid(k, :)) .* S(on, :), 2) / 3;
    vol = vol + accumarray(k, part, [n 1]);
    for j = 1:3
        M(:, j) = M(:, j) + accumarray(k, part .* (0.75 * C(on, j) + 0.25 * mid(k, j)), [n 1]);
    end
end
c = M ./ vol;
S = S ./ vecnorm(S, 2, 2);
on = F(:, 6) > 0;
q = [along(S, C - c(F(:, 5), :)); along(S(on, :), c(F(on, 6), :) - C(on, :)); ...
    along(S(on, :), c(F(on, 6), :) - c(F(on, 5), :))];
v = min(vol);
[q, i] = min(q);
of = [F(:, 5); F(on, 6); F(on, 5)];
of = of(i);
end

function a = along(n, d)
a = sum(n .* d, 2) ./ vecnorm(d, 2, 2);
end
