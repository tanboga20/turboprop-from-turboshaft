function S = solid(A, mat, o)
%SOLID One propeller blade as a mesh of solid blocks, for its strength in ANSYS Mechanical APDL.
%   S = gbd.flow.solid(A, mat) with A of gbd.flow.calculate (the blade, its angle, speed and air
%   load at one flight point) and mat, the id of data/blades/materials.csv.
%   S = gbd.flow.solid(A, mat, o): o.side blocks along each side of a section (12), .edge round its
%   nose and round its tail (4, even), .shank .neck .span along the round shank, from there to the
%   first section and along the blade (4, 6, 30).
%
%   Shape: that of gbd.blade.body, whose mass and stress stand beside the result. A round shank from
%   0.10 R, half way to the first section; from there it runs smoothly into that section. The
%   sections are those of the flow mesh (gbd.flow.layers): on cylinders round the shaft, at the
%   angle of the flight point, out to R. A hollow blade, or one filled with foam, has the wall that
%   gbd.blade.body takes: the hollow is the section itself, made smaller about its centroid.
%
%   Frame [m]: x along the blade, z along the shaft with the air; the blade turns towards +y.
%   S: .node (n x 3), .station .loop .level (n x 1) where a node stands: the section, the place round
%     it (1 middle of the tail, up the upper side, then the nose), 0 outside to 4 on the line in
%     the middle; .corner (n x 1) true for the corners of the blocks.
%     .block (m x 20) node numbers in the order of the element SOLID186, .material (m x 1) 1 wall,
%     2 foam, 3 steel sleeve; .materials table: number, density [kg/m³], E_along, E_across, G [Pa],
%     nu and the source.
%     .r radius of every section [m], .angle between its chord and the disc of the propeller [rad],
%     .first the first section of the blade itself, .nose .upper .lower places round a section,
%     .hollow true for a blade that is empty inside. .volume of every block [m³], .smallest Jacobian
%     over the largest within one block, .mass [kg].
%     .force (n x 3) the air's force on the nodes [N] as the app finds it (at a quarter of the
%     chord), .body the result of gbd.blade.body, .Mt .Mq the bending moments of thrust and torque
%     at the root [N·m] in it.

if nargin < 3
    o = struct('side', 12, 'edge', 4, 'shank', 4, 'neck', 6, 'span', 30);
end
B = A.B;
data = gbd.blade.data().materials;
row = data(data.id == string(mat), :);
body = gbd.blade.body(B, row, A.rpm, A.R);
n = 2 * o.side;
m = 2 * o.edge;
N = 2 * n + 2 * m;
R = B.D / 2;
r1 = B.r(1);

% the sections: two steps to a block
mid = (body.root + r1) / 2;
r = [linspace(body.root, mid, 2 * o.shank + 1), ...
    mid + (r1 - mid) * (1:2 * o.neck) / (2 * o.neck), ...
    r1 + (R - r1) * (1:2 * o.span) / (2 * o.span)];
first = 2 * (o.shank + o.neck) + 1;
K = numel(r);
composite = row.shank_share > 0;
solidOne = row.share == 1;
tube = 1 - row.share;                               % the share of the shank that is empty
if composite
    % the steel sleeve: the mass of gbd.blade.body as a tube of steel
    steel = data.rho(data.id == "steel");
    sleeve = body.mass * row.shank_share;
    tube = max(0.1, 1 - sleeve / (r1 - body.root) / (steel * pi / 4 * body.shank^2));
end
[O, I, M] = deal(zeros(N, K));                      % outside, inner border of the wall, middle line
full = false(N, K);                                 % behind the end of the hollow the blade is solid
for k = first:K
    [O(:, k), I(:, k), M(:, k), full(:, k)] = blade(r(k));
end

% the shank and the neck: a cubic whose ends keep the direction of the shank and of the blade
up = pi / 180 * 30;                                 % nose and tail of the round section: 60 degrees each
a = [linspace(0, up, m / 2 + 1), up + (pi - 2 * up) * (1:n) / n, pi - up + up * (1:m / 2) / (m / 2)]';
a = [a; 2 * pi - flipud(a(2:end - 1))];
beta1 = angle_(r1);
round_ = -body.shank / 2 * exp(1i * (a - beta1));
in = sqrt(tube);
if solidOne
    in = 0.6;
end
d = 1e-3 * (R - r1);
[O2, I2, M2] = blade(r1 + d);
s = min(1, max(0, (r(1:first) - mid) / (r1 - mid)));
h1 = s.^2 .* (3 - 2 * s);
h2 = (r1 - mid) * s.^2 .* (s - 1);
join = @(p, q, q2) p .* (1 - h1) + q .* h1 + (q2 - q) / d .* h2;
Mr = 0.7 * in * middle(round_);                      % the middle line stays inside the core
[O1, I1, M1] = deal(O(:, first), I(:, first), M(:, first));
O(:, 1:first) = join(round_, O1, O2);
I(:, 1:first) = join(in * round_, I1, I2);
M(:, 1:first) = join(Mr, M1, M2);

% every point of a section: five levels from the outside to the middle line, where both sides meet
P = zeros(N, 5, K);
P(:, 1, :) = O;
P(:, 2, :) = (O + I) / 2;
P(:, 3, :) = I;
P(:, 4, :) = (I + M) / 2;
P(:, 5, :) = M;
wrap = reshape(min(1, max(0, (r - mid) / (r1 - mid))), 1, 1, []);
wrap = wrap.^2 .* (3 - 2 * wrap);
rr = reshape(r, 1, 1, []);
x = rr .* (1 - wrap + wrap .* cos(real(P) ./ rr));
y = (1 - wrap) .* real(P) + wrap .* rr .* sin(real(P) ./ rr);
XYZ = [x(:), y(:), reshape(imag(P), [], 1)];

% one number for each point: on the middle line the upper and the lower side share theirs
flat = reshape(1:N * 5, N, 5);
low = mod(N + 1 - (1:N) + 0, N) + 1;                % the place across the section
side = m / 2 + 1:m / 2 + 1 + n;
flat(low(side), 5) = flat(side, 5);
flat([1:m / 2, N - m / 2 + 1:N], 5) = flat(m / 2 + 1, 5);
flat(m / 2 + 2 + n:m / 2 + n + m, 5) = flat(m / 2 + 1 + n, 5);
id = flat + reshape((0:K - 1) * 5 * N, 1, 1, []);

% the blocks: the wall, and inside it the core
at = @(j, l, k) reshape(id(sub2ind([N, 5, K], mod(j - 1, N) + 1, l, k)), [], 1);
[j, k] = ndgrid(1:2:N, 1:2:K - 2);
[E, kind, where] = deal(cell(1, 2));
for part = 1:2
    l = 2 * part - 1 + 0 * j;
    c = @(dj, dl, dk) at(j + dj, l + dl, k + dk);
    E{part} = [c(0, 0, 0), c(2, 0, 0), c(2, 2, 0), c(0, 2, 0), c(0, 0, 2), c(2, 0, 2), c(2, 2, 2), c(0, 2, 2), ...
        c(1, 0, 0), c(2, 1, 0), c(1, 2, 0), c(0, 1, 0), c(1, 0, 2), c(2, 1, 2), c(1, 2, 2), c(0, 1, 2), ...
        c(0, 0, 1), c(2, 0, 1), c(2, 2, 1), c(0, 2, 1)];
    kind{part} = ones(numel(j), 1);
    where{part} = k(:);
end
if composite
    kind{1}(where{1} < first) = 3;
    kind{2}(:) = 2;
    kind{2}(where{2} < first) = 0;
elseif ~solidOne
    kind{2}(:) = 0;
end
next = mod(j + 1, N) + 1;
kind{2}(full(sub2ind([N, K], j, k)) & full(sub2ind([N, K], next, k)) & ...
    full(sub2ind([N, K], j, k + 2)) & full(sub2ind([N, K], next, k + 2))) = 1;
E = vertcat(E{:});
kind = vertcat(kind{:});
E = E(kind > 0, :);
kind = kind(kind > 0);
[used, ~, new] = unique(E);
E = reshape(new, size(E));
[lo, V] = jacobian(E, XYZ(used, :));
if sum(V) < 0                                       % count the points of a section the other way round
    E = E(:, [5:8, 1:4, 13:16, 9:12, 17:20]);
    [lo, V] = jacobian(E, XYZ(used, :));
end

[p, l, k] = ind2sub([N, 5, K], used);
S = struct('node', XYZ(used, :), 'station', k, 'loop', p, 'level', l - 1);
S.corner = false(numel(used), 1);
S.corner(E(:, 1:8)) = true;
S.block = E;
S.material = kind;
S.materials = properties();
S.r = r;
S.first = first;
S.hollow = ~solidOne && ~composite;
S.angle = arrayfun(@angle_, r);
S.nose = m / 2 + 1 + n + m / 2;
S.upper = m / 2 + 2:m / 2 + n;
S.lower = low(S.upper);
S.volume = V;
S.smallest = min(lo);
S.mass = sum(V .* S.materials.rho(arrayfun(@(q) find(S.materials.number == q), kind)));
S.force = air();
S.body = body;
[S.Mt, S.Mq] = moments();

% ---------------------------------------------------------------------------------------------

    function b = angle_(q)
        b = (value('beta', q) + A.turn) * pi / 180;
    end

    function v = value(name, q)
        v = interp1(B.r, B.(name), min(q, B.r(end)), 'pchip');
    end

    function [out, inner, line, full] = blade(q)
        Q = gbd.flow.sectionLoop(B.family, value('tc', q), value('cld', q), n, m);
        w = complex(Q(:, 1), Q(:, 2));
        line = middle(w);
        if solidOne
            inner = line + 0.6 * (w - line);
            full = false(size(w));
        else
            [inner, line, full] = wall(w, line);
        end
        t = -value('c', q) * exp(-1i * angle_(q));
        [out, inner, line] = deal(t * w, t * inner, t * line);
    end

    function line = middle(w)
        % half way between the two sides; round the nose and round the tail one point
        line = w;
        i = m / 2 + 1 + (0:n);
        half = (w(i) + w(mod(N + 1 - i, N) + 1)) / 2;
        line(i) = half;
        line(mod(N + 1 - i, N) + 1) = half;
        line([1:m / 2, N - m / 2 + 1:N]) = half(1);
        line(m / 2 + 2 + n:m / 2 + n + m) = half(end);
    end

    function [inner, line, full] = wall(w, line)
        % where the wall ends. gbd.blade.body takes away the share 1 - s of the area and (1 - s)^2 of
        % the second moment: that is the section itself, sqrt(1 - s) times as large, about its centroid.
        f = sqrt(1 - row.share);
        i = m / 2 + 1 + (0:n);
        up_ = w(i);
        low_ = w(mod(N + 1 - i, N) + 1);
        aft = real(line) > 0;
        % the nose half: its points move along the hollow, to stand opposite those outside
        inner = f * w;
        for side_ = {i, mod(N + 1 - i, N) + 1}
            v = w(side_{1});
            x_ = real(v) - (1 - f) * real(v) .* abs(real(v) / real(v(end))).^min(2, 0.8 / (1 - f) - 1);
            inner(side_{1}) = complex(x_, interp1(f * real(v), f * imag(v), x_, 'pchip', 'extrap'));
        end
        both = middle(inner);
        % the tail half: the blocks stand across the section. Behind the end of the hollow its place
        % goes on a tenth of the section thick, so that no block runs out to nothing: it is filled.
        last = min(real(up_(1)), real(low_(1)));
        v = min(last, max(0, real(line)));
        [half, mid_] = across(v);
        [half2, mid2] = across(min(last, v / f));
        in_ = v <= f * last;
        full = aft & ~in_;
        off = f * mid2 - mid_;                          % how far the middle of the hollow lies above
        [x_, one] = unique(v + 10 * ~in_);
        one = one(x_ < 5);
        off = half .* interp1(v(one), off(one) ./ half(one), v, 'nearest', 'extrap');
        tail_ = line + 1i * off + max(0.1, in_ .* f .* half2 ./ half) .* (w - line);
        inner(aft) = tail_(aft);
        both(aft) = line(aft) + 1i * off(aft);
        line = both;

        function [h, c] = across(x_)
            y1 = interp1(real(up_), imag(up_), x_, 'pchip');
            y2 = interp1(real(low_), imag(low_), x_, 'pchip');
            h = (y1 - y2) / 2;
            c = (y1 + y2) / 2;
        end
    end

    function T = properties()
        T0 = readtable(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'flow', 'elastic.csv'), ...
            'Delimiter', ';', 'TextType', 'string', 'Encoding', 'UTF-8');
        ids = [string(mat); "foam"; "steel"];
        have = unique(kind);
        T = table();
        for q = have'
            e = T0(T0.id == ids(q), :);
            G = e.G_GPa;
            if isnan(G)
                G = e.E_along_GPa / 2 / (1 + e.nu);
            end
            rho = [row.rho, 176, NaN];              % the foam of gbd.blade.body
            if q == 3                               % the sleeve weighs what gbd.blade.body gives it
                rho(3) = sleeve / sum(V(kind == 3));
            end
            T = [T; table(q, rho(q), 1e9 * e.E_along_GPa, 1e9 * e.E_across_GPa, 1e9 * G, e.nu, e.source, ...
                'VariableNames', {'number', 'rho', 'E_along', 'E_across', 'G', 'nu', 'source'})]; %#ok<AGROW>
        end
    end

    function F = air()
        % thrust and torque load of one blade, shared out to the nodes on the outside of each section
        F = zeros(size(S.node));
        edge = min([r1, (r(first:end - 1) + r(first + 1:end)) / 2, R], B.r(end));   % the app's load ends there
        fine = unique([edge, B.r(:)']);
        for q = 1:2
            load_ = {A.R.dT(:, 1), A.R.dQ(:, 1) ./ B.r(:)};
            f = interp1(B.r, load_{q} / B.blades, fine);
            total = cumtrapz(fine, f);
            part = diff(interp1(fine, total, edge));
            for z = first:K
                on = find(S.station == z & S.level == 0);
                t = exp(1i * angle_(r(z))) / value('c', r(z));
                along = -real(complex(r(z) * atan2(S.node(on, 2), S.node(on, 1)), S.node(on, 3)) * t);
                quarter = min(along) + 0.25;
                w = pinv([ones(1, numel(on)); along']) * [1; quarter];
                F(on, 4 - q) = F(on, 4 - q) - part(z - first + 1) * w;
            end
        end
    end

    function [t, q] = moments()
        % as gbd.blade.body adds them up
        x0 = linspace(body.root, r1, 13)';
        x0 = [x0(1:end - 1); B.r(:)];
        f = [zeros(12, 1); A.R.dT(:, 1) / B.blades];
        g = [zeros(12, 1); A.R.dQ(:, 1) ./ B.r(:) / B.blades];
        t = trapz(x0, f .* x0) - body.root * trapz(x0, f);
        q = trapz(x0, g .* x0) - body.root * trapz(x0, g);
    end
end

function [lo, V] = jacobian(E, X)
% every block at the 27 points of Gauss: its volume, and its smallest Jacobian over the largest
g = [-sqrt(0.6), 0, sqrt(0.6)];
w = [5, 8, 5] / 9;
c = [-1 -1 -1; 1 -1 -1; 1 1 -1; -1 1 -1; -1 -1 1; 1 -1 1; 1 1 1; -1 1 1; ...
    0 -1 -1; 1 0 -1; 0 1 -1; -1 0 -1; 0 -1 1; 1 0 1; 0 1 1; -1 0 1; -1 -1 0; 1 -1 0; 1 1 0; -1 1 0];
XE = reshape(X(E', :), 20, [], 3);
[V, D] = deal(zeros(size(E, 1), 27));
q = 0;
for a = 1:3
    for b = 1:3
        for d = 1:3
            q = q + 1;
            G = slopes([g(a), g(b), g(d)]);
            J = zeros(size(E, 1), 3, 3);
            for i = 1:3
                for l = 1:3
                    J(:, i, l) = G(:, i)' * XE(:, :, l);
                end
            end
            D(:, q) = J(:, 1, 1) .* (J(:, 2, 2) .* J(:, 3, 3) - J(:, 2, 3) .* J(:, 3, 2)) - ...
                J(:, 1, 2) .* (J(:, 2, 1) .* J(:, 3, 3) - J(:, 2, 3) .* J(:, 3, 1)) + ...
                J(:, 1, 3) .* (J(:, 2, 1) .* J(:, 3, 2) - J(:, 2, 2) .* J(:, 3, 1));
            V(:, q) = w(a) * w(b) * w(d) * D(:, q);
        end
    end
end
V = sum(V, 2);
lo = min(D, [], 2) ./ max(D, [], 2);

    function G = slopes(p)
        G = zeros(20, 3);
        for s = 1:20
            e = c(s, :);
            f = 1 + p .* e;
            if all(e)
                t = p * e' - 2;
                for z = 1:3
                    o = [1:z - 1, z + 1:3];
                    G(s, z) = e(z) * prod(f(o)) * (t + f(z)) / 8;
                end
            else
                z0 = find(e == 0);
                o = [1:z0 - 1, z0 + 1:3];
                G(s, z0) = -2 * p(z0) * prod(f(o)) / 4;
                G(s, o(1)) = e(o(1)) * f(o(2)) * (1 - p(z0)^2) / 4;
                G(s, o(2)) = e(o(2)) * f(o(1)) * (1 - p(z0)^2) / 4;
            end
        end
    end
end
