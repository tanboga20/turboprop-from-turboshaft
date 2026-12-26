function [M, ok, d, C] = solve(M, seeds, heavy)
%SOLVE Move the entities of a drawing until its constraints and driving dimensions hold.
%   [M, ok] = gbd.sketch.geom.solve(M, seeds, heavy): seeds are the ids from which the
%   linked entities are found, only they are touched. Those on locked layers do not move; the
%   places heavy, [id n] rows (n from 1 an end or a corner, else the whole entity), only
%   when it does not go without. ok is false, and M as it was, when no
%   position fulfils every link (gbd.sketch.geom.links).
%
%   Unknowns: the ends of lines, the centre and radius of circles, the centre, radius and end
%   angles of arcs, the corners and bulges of polylines. The smallest weighted change that
%   closes the linearised equations is taken again and again (Gauss-Newton steps with the
%   least norm, halved while they make it worse), so what is not held by a link stays where
%   it is. Arcs and circles keep their radius, lines that turn their length, and the smooth
%   joints of a polyline stay smooth, unless a link sets them or the links cannot be
%   fulfilled so. Where an arc touches at an end that is tied, its direction there is made
%   the same; its distance would say nothing, being the largest there.
%   The links hold within 1e-9 mm at the end; an angle counts with the length of its sides.
%
%   With four outputs nothing is moved: gbd.sketch.geom.misses.

ok = false;
C = gbd.sketch.geom.links(M);
d = zeros(1, numel(C));
if isempty(C)
    ok = true;
    return
end
if nargout > 2
    move = find(~strcmp({C.type}, 'fixed'));
    refs = vertcat(C(move).refs);
    if ~isempty(refs)
        [x, V] = unknowns(M, find(ismember([M.entities.id], refs(:, 1))));
        L = addressed(M, C(move), V, x);
        for k = 1:numel(move)
            d(move(k)) = max(abs(L(k).f(x(L(k).at))));
        end
    end
    return
end
of = cellfun(@(r) r(:, 1).', {C.refs}, 'UniformOutput', false);
ids = seeds;
while true                                          % everything linked to the seeds
    in = cellfun(@(r) any(ismember(r, ids)), of);
    more = unique([ids, of{in}]);
    if numel(more) == numel(unique(ids))
        break
    end
    ids = more;
end
C = C(in);
if isempty(C)
    ok = true;
    return
end
rows = find(ismember([M.entities.id], ids));
locked = {M.layers([M.layers.locked]).name};
fixed = arrayfun(@(c) c.refs(1), C(strcmp({C.type}, 'fixed')));
C(strcmp({C.type}, 'fixed')) = [];
if isempty(C)
    ok = true;
    return
end
[x, V] = unknowns(M, rows);
w = ones(size(x));
last = false(size(x));                              % the places heavy
for v = V
    e = M.entities(v.row);
    weight = 1;
    if any(e.id == fixed) || any(strcmp(e.layer, locked))
        weight = 0;
    end
    w(v.at) = weight * v.weight;
    for n = heavy(heavy(:, 1) == e.id, 2).'
        at = v.at;
        if n >= 1 && any(strcmp(e.type, {'line', 'polyline'}))
            at = v.at(2 * n + [-1 0]);
        end
        last(at) = true;
    end
end
C = smooth(M, C);
[shape, long] = inner(M, rows, C);
soft = {[shape, long], shape, C([])};               % first the lengths are given up, then the rest
for held1 = [true false]
    if held1 && ~any(last)
        continue
    end
    for k = 1 + isempty(long):3
        if k == 3 && (held1 || isempty(shape))      % the places heavy give way before it
            continue
        end
        z = w .* (1 - (1 - 0.01 * ~held1) * last);
        [y, done] = newton(x, z, addressed(M, [C, soft{k}], V, x));
        if done
            [N, done] = written(M, V, x, y);
            if done
                M = N;
                ok = true;
                return
            end
        end
    end
end
end

function [x, V] = unknowns(M, rows)
% The numbers of the entities in one column, lengths in mm; V: row, at (their places in x),
% scale (mm per rad of an angle, per 1 of a bulge) and weight of each.
x = zeros(0, 1);
V = reshape(struct('row', {}, 'at', {}, 'scale', {}, 'weight', {}), 1, 0);
for i = rows
    e = M.entities(i);
    g = e.geom;
    scale = 1;
    p = reshape(g.p.', [], 1);
    switch e.type
        case 'circle'
            v = [p; g.r];
        case 'arc'
            scale = g.r;
            sweep = mod(g.a1 - g.a0, 360);
            v = [p; g.r; g.r * (pi / 180) * [g.a0; g.a0 + sweep + 360 * (sweep == 0)]];
        case 'polyline'
            chord = vecnorm(circshift(g.p, -1, 1) - g.p, 2, 2);
            scale = max(chord / 2, 1e-6);
            v = [p; g.b .* scale];
        otherwise
            v = p;
    end
    weight = ones(size(v));
    if strcmp(e.type, 'polyline')
        weight(numel(p) + find(g.b == 0)) = 0;      % a straight piece stays straight
    end
    V(end + 1) = struct('row', i, 'at', numel(x) + (1:numel(v)).', 'scale', scale, 'weight', weight); %#ok<AGROW>
    x = [x; v]; %#ok<AGROW>
end
end

function [M, ok] = written(M, V, x, y)
% The drawing with the new numbers, each entity checked; false when one is none any more or
% an arc turned inside out. An entity that did not move keeps its numbers to the last bit.
ok = true;
for v = V
    if max(abs(x(v.at) - y(v.at))) <= 1e-13
        continue
    end
    e = M.entities(v.row);
    u = y(v.at);
    n = size(e.geom.p, 1);
    p = reshape(u(1:2 * n), 2, []).';
    same = abs(p - e.geom.p) <= 1e-13;
    p(same) = e.geom.p(same);
    e.geom.p = p;
    switch e.type
        case {'circle', 'arc'}
            if abs(u(3) - e.geom.r) > 1e-13
                e.geom.r = u(3);
            end
            if strcmp(e.type, 'arc')
                a = u(4:5) / v.scale * (180 / pi);
                full = mod(e.geom.a1 - e.geom.a0, 360) == 0;
                ok = ok && (full || (a(2) - a(1) > 0 && a(2) - a(1) < 360));
                if max(abs(u(4:5) - x(v.at(4:5)))) > 1e-13 && ~full
                    e.geom.a0 = mod(a(1), 360);
                    e.geom.a1 = mod(a(2), 360);
                end
            end
        case 'polyline'
            b = u(2 * n + 1:end) ./ v.scale;
            b(e.geom.b == 0) = 0;
            ok = ok && all(sign(b) == sign(e.geom.b));
            moved = abs(b - e.geom.b) > 1e-14;
            e.geom.b(moved) = b(moved);
    end
    [f, msg] = gbd.sketch.geom.checked(e);
    ok = ok && isempty(msg) && isequal(size(f.geom.p), size(e.geom.p));
    if ~ok
        return
    end
    M.entities(v.row) = f;
end
end

function [C, D] = inner(M, rows, links)
% What keeps the shape. C: the radius of each arc and circle that no other link sets, and
% the smooth joints of the polylines. D: the length of the lines that a link may turn.
C = links([]);
D = C;
turns = links(ismember({links.type}, {'parallel', 'perpendicular', 'steep', 'dim_angle'}));
for ref = unique([zeros(0, 2); vertcat(turns.refs)], 'rows').'
    D(end + 1) = struct('type', 'length', 'refs', ref.', 'value', gbd.sketch.geom.lengths(pieceOf(M, ref)), ...
        'dir', 0, 'way', [], 'from', 0); %#ok<AGROW>
end
sets = links(ismember({links.type}, {'dim_radius', 'dim_diameter', 'equal'}));
set1 = [zeros(0, 2); vertcat(sets.refs)];
for i = rows
    e = M.entities(i);
    if any(strcmp(e.type, {'circle', 'arc'})) && ~any(set1(:, 1) == e.id)
        C(end + 1) = struct('type', 'dim_radius', 'refs', [e.id, 0], 'value', e.geom.r, 'dir', 0, ...
            'way', [], 'from', 0); %#ok<AGROW>
    end
    if ~strcmp(e.type, 'polyline') || ~any(e.geom.b)
        continue
    end
    P = gbd.sketch.geom.pieces(e.type, e.geom);
    n = size(P, 1);
    for k = find(P(:, 7) > 0).'
        if ~any(set1(:, 1) == e.id & abs(set1(:, 2)) == k)
            C(end + 1) = struct('type', 'dim_radius', 'refs', [e.id, -k], 'value', P(k, 7), 'dir', 0, ...
                'way', [], 'from', 0); %#ok<AGROW>
        end
    end
    for k = 1:n - ~e.geom.closed
        j = mod(k, n) + 1;
        if (P(k, 7) > 0 || P(j, 7) > 0) && abs(heading(P(k, :), 1) * [0 1; -1 0] * heading(P(j, :), 0).') < 1e-7 ...
                && heading(P(k, :), 1) * heading(P(j, :), 0).' > 0
            C(end + 1) = struct('type', 'smooth', 'refs', [e.id k; e.id j], 'value', sizeOf(P([k j], :)), ...
                'dir', 0, 'way', [1 0], 'from', 0); %#ok<AGROW>
        end
    end
end
end

function C = smooth(M, C)
% Tangent links whose pieces are tied together at an end as links of their directions there
% (type 'smooth', way the ends: 0 the start, 1 the end of the piece); horizontal and
% vertical ones of a line that is far from it as links of its angle (type 'steep').
ties = C(strcmp({C.type}, 'coincident'));
for i = 1:numel(C)
    refs = C(i).refs;
    if any(strcmp(C(i).type, {'horizontal', 'vertical'})) && size(refs, 1) == 1
        P = pieceOf(M, refs);
        across = abs(P(3:4) - P(1:2));
        C(i).dir = 90 * strcmp(C(i).type, 'vertical');
        if across(1 + (C(i).dir > 0)) < 0.5 * norm(across)
            C(i).type = 'steep';
        end
    elseif strcmp(C(i).type, 'tangent')
        for t = ties
            [there, at] = ismember(refs(:, 1), t.refs(:, 1));
            if ~all(there) || refs(1, 1) == refs(2, 1)
                continue
            end
            ends = [endOf(M, refs(1, :), t.refs(at(1), 2)), endOf(M, refs(2, :), t.refs(at(2), 2))];
            if ~any(isnan(ends))
                C(i).type = 'smooth';
                C(i).way = ends;
                C(i).value = sizeOf([pieceOf(M, refs(1, :)); pieceOf(M, refs(2, :))]);
                break
            end
        end
    end
end
end

function P = pieceOf(M, ref)
e = M.entities([M.entities.id] == ref(1));
P = gbd.sketch.geom.pieces(e.type, e.geom);
P = P(ref(2), :);
end

function f = endOf(M, ref, n)
% Which end of the piece ref the place n of its entity is, NaN for neither.
e = M.entities([M.entities.id] == ref(1));
f = NaN;
if n == ref(2)
    f = 0;
elseif n == ref(2) + 1 || (strcmp(e.type, 'polyline') && e.geom.closed && n == 1 && ref(2) == size(e.geom.p, 1))
    f = 1;
end
if strcmp(e.type, 'circle')
    f = NaN;
end
end

function s = sizeOf(P)
% The length by which an angle between pieces counts: the smaller radius.
s = min(P(P(:, 7) > 0, 7));
end

function t = heading(P, f)
% The direction of a piece at its start (f 0) or its end (f 1).
if P(7) == 0
    t = (P(3:4) - P(1:2)) / norm(P(3:4) - P(1:2));
else
    a = P(8) + f * P(9) + 90 * sign(P(9));
    t = [cosd(a), sind(a)];
end
end

function [x, ok] = newton(x, w, L)
% Steps of the least weighted norm until every link holds.
ok = false;
F = residuals(L, x);
least = norm(F);
for step = 1:60
    if max(abs(F)) <= 1e-11
        break
    end
    J = jacobian(L, x);
    d = w .* lsqminnorm(J * spdiags(w, 0, numel(w), numel(w)), -F);
    t = 1;
    while true
        y = x + t * d;
        G = residuals(L, y);
        if all(isfinite(G)) && (norm(G) < least || t < 1e-3)
            break
        elseif t < 1e-6
            return
        end
        t = t / 2;
    end
    if norm(G) >= least || (least > 1e-6 && norm(G) > 0.999 * least)
        break                                       % as good as the numbers or the links allow
    end
    x = y;
    F = G;
    least = norm(F);
end
ok = max(abs(F)) <= 1e-9;
end

function F = residuals(L, x)
F = cell(numel(L), 1);
for k = 1:numel(L)
    F{k} = L(k).f(x(L(k).at));
end
F = vertcat(F{:});
end

function J = jacobian(L, x)
% The derivatives of the residuals, by steps along the imaginary axis: exact to rounding.
H = 1e-30;
part = cell(numel(L), 3);
m = 0;
for k = 1:numel(L)
    v = x(L(k).at);
    n = numel(v);
    for j = 1:n
        u = v;
        u(j) = u(j) + 1i * H;
        g = imag(L(k).f(u)) / H;
        if j == 1
            G = zeros(numel(g), n);
        end
        G(:, j) = g;
    end
    q = size(G, 1);
    part(k, :) = {repmat(m + (1:q).', n, 1), repelem(L(k).at, q, 1), G(:)};
    m = m + q;
end
J = sparse(vertcat(part{:, 1}), vertcat(part{:, 2}), vertcat(part{:, 3}), m, numel(x));
end

function L = addressed(M, C, V, x)
% Each link with the places of its unknowns in x (at) and its residual f of them [mm].
L = struct('at', {}, 'f', {});
places = {'coincident', 'dim_linear', 'dim_aligned'};
for c = C
    R = cell(1, size(c.refs, 1));
    at = cell(1, numel(R));
    for k = 1:numel(R)
        v = V(arrayfun(@(v) M.entities(v.row).id == c.refs(k, 1), V));
        e = M.entities(v.row);
        place = any(strcmp(c.type, places)) || (strcmp(c.type, 'on') && k == 1) ...
            || (any(strcmp(c.type, {'horizontal', 'vertical'})) && numel(R) == 2);
        if strcmp(c.type, 'smooth')
            [at{k}, R{k}] = turner(e, v, c.refs(k, 2), c.way(k));
        else
            [at{k}, R{k}] = reader(e, v, c.refs(k, 2), place);
        end
    end
    n = numel(at{1});
    if isscalar(R)
        g = {R{1}, []};
    else
        g = {@(u) R{1}(u(1:n)), @(u) R{2}(u(n + 1:end))};
    end
    all1 = vertcat(at{:});
    L(end + 1) = struct('at', all1, 'f', equation(c, g{1}, g{2}, x(all1))); %#ok<AGROW>
end
end

function [at, f] = reader(e, v, n, place)
% The unknowns a place or a piece depends on and the function that gives, of them, a place
% as [x y], a straight piece as [x0 y0 x1 y1], a round one as [cx cy r].
switch e.type
    case 'line'
        if place
            at = v.at(2 * n + [-1; 0]);
        else
            at = v.at(1:4);
        end
        f = @(u) u.';
    case {'circle', 'arc'}
        if ~place
            at = v.at(1:3);
            f = @(u) u.';
        elseif n == 0
            at = v.at(1:2);
            f = @(u) u.';
        else
            at = v.at([1 2 3, 3 + n]);
            s = v.scale;
            f = @(u) [u(1) + u(3) * cos(u(4) / s), u(2) + u(3) * sin(u(4) / s)];
        end
    case 'polyline'
        K = size(e.geom.p, 1);
        k = abs(n);
        if place && n > 0
            at = v.at(2 * n + [-1; 0]);
            f = @(u) u.';
        else
            j = mod(k, K) + 1;
            at = v.at([2 * k - 1; 2 * k; 2 * j - 1; 2 * j]);
            f = @(u) u.';
            if e.geom.b(k) ~= 0
                at = [at; v.at(2 * K + k)];
                f = @(u) arcOf(u, v.scale(k), sign(e.geom.b(k)));
                if place
                    f = @(u) firstTwo(arcOf(u, v.scale(k), sign(e.geom.b(k))));
                end
            end
        end
    otherwise
        at = v.at(2 * n + [-1; 0]);
        f = @(u) u.';
end
end

function [at, f] = turner(e, v, n, last)
% The unknowns the direction of a piece at its start (last 0) or its end (1) depends on and
% the function that gives it of them.
if strcmp(e.type, 'arc')
    at = v.at(4 + last);
    f = @(u) [-sin(u / v.scale), cos(u / v.scale)];
    return
end
[at, f] = reader(e, v, n, false);
if numel(at) == 5
    s = v.scale(n);
    f = @(u) bent([u(3) - u(1), u(4) - u(2)], u(5) / s, 2 * last - 1);
else
    f = @(u) [u(3) - u(1), u(4) - u(2)];
end
end

function d = bent(d, b, side)
% The chord d of an arc with the bulge b turned by half its sweep to its end (side 1) or
% back to its start (-1).
c = (1 - b ^ 2) / (1 + b ^ 2);
s = side * 2 * b / (1 + b ^ 2);
d = [d(1) * c - d(2) * s, d(2) * c + d(1) * s];
end

function p = firstTwo(p)
p = p(1:2);
end

function c = arcOf(u, scale, side)
% Centre and radius of the arc between two corners with the bulge u(5) / scale.
b = u(5) / scale;
d = [u(3) - u(1), u(4) - u(2)];
c = [(u(1) + u(3)) / 2 - d(2) * (1 - b ^ 2) / (4 * b), (u(2) + u(4)) / 2 + d(1) * (1 - b ^ 2) / (4 * b), ...
    len(d) * (1 + b ^ 2) / (4 * b) * side];
end

function f = equation(c, a, b, v)
% The residual of a link, a column of lengths; v the unknowns now, from which the side of a
% tangent and the direction of a dimension are read.
way = @(p) p(3:4) - p(1:2);
round1 = @(p) numel(p) == 3;
switch c.type
    case 'coincident'
        f = @(u) (a(u) - b(u)).';
    case {'horizontal', 'vertical'}
        k = 1 + strcmp(c.type, 'horizontal');
        pick = @(p, k) p(k);
        if isempty(b)
            f = @(u) pick(way(a(u)), k);
        else
            f = @(u) pick(b(u) - a(u), k);
        end
    case 'steep'
        f = @(u) len(way(a(v))) * nearestTurn([cosd(c.dir), sind(c.dir)], way(a(u)), false);
    case 'length'
        f = @(u) len(way(a(u))) - c.value;
    case 'smooth'
        f = @(u) c.value * nearestTurn(a(u), b(u), false);
    case {'parallel', 'perpendicular'}
        size1 = sqrt(len(way(a(v))) * len(way(b(v))));
        square = strcmp(c.type, 'perpendicular');
        f = @(u) size1 * nearestTurn(way(a(u)), way(b(u)), square);
    case 'on'
        f = @(u) gap(b(u), a(u));
        if ~round1(b(v))
            f = @(u) aside(b(u), a(u));
        end
    case 'tangent'
        p = a(v);
        q = b(v);
        if round1(p) && round1(q)
            far = len(q(1:2) - p(1:2));
            if abs(far - p(3) - q(3)) <= abs(far - abs(p(3) - q(3)))
                f = @(u) apart(a(u), b(u), 1, 1);
            else
                s = sign(p(3) - q(3)) + (p(3) == q(3));
                f = @(u) apart(a(u), b(u), s, -s);
            end
        elseif round1(q)
            s = sign(aside(p, q(1:2))) + (aside(p, q(1:2)) == 0);
            f = @(u) offLine(a(u), b(u), s);
        else
            s = sign(aside(q, p(1:2))) + (aside(q, p(1:2)) == 0);
            f = @(u) offLine(b(u), a(u), s);
        end
    case 'equal'
        if round1(a(v))
            last = @(p) p(3);
            f = @(u) last(a(u)) - last(b(u));
        else
            f = @(u) len(way(a(u))) - len(way(b(u)));
        end
    case 'concentric'
        first = @(p) p(1:2).';
        f = @(u) first(a(u)) - first(b(u));
    case 'dim_linear'
        d = [cosd(c.dir); sind(c.dir)];
        s = sign((b(v) - a(v)) * d);
        s = s + (s == 0);
        f = @(u) s * ((b(u) - a(u)) * d) - c.value;
    case 'dim_aligned'
        f = @(u) len(b(u) - a(u)) - c.value;
    case {'dim_radius', 'dim_diameter'}
        last = @(p) p(3);
        f = @(u) last(a(u)) - c.value / (1 + strcmp(c.type, 'dim_diameter'));
    case 'dim_angle'
        s1 = sign(way(a(v)) * c.way(1, :).');
        s2 = sign(way(b(v)) * c.way(2, :).');
        size1 = sqrt(len(way(a(v))) * len(way(b(v))));
        f = @(u) size1 * turnTo(s1 * way(a(u)), s2 * way(b(u)), c.value);
    otherwise
        error('gbd:sketch:op', 'Unknown constraint: %s.', c.type);
end
end

function l = len(d)
l = sqrt(d(1) ^ 2 + d(2) ^ 2);
end

function g = gap(c, p)
g = len(p - c(1:2)) - c(3);
end

function s = aside(p, q)
% How far the point q lies to the left of the line through p.
d = p(3:4) - p(1:2);
s = (d(1) * (q(2) - p(2)) - d(2) * (q(1) - p(1))) / len(d);
end

function g = offLine(p, c, s)
g = s * aside(p, c(1:2)) - c(3);
end

function g = apart(p, q, s, t)
g = len(q(1:2) - p(1:2)) - s * p(3) - t * q(3);
end

function a = nearestTurn(d, e, square)
% The angle [rad] from the nearest parallel or, with square, perpendicular direction.
cross1 = d(1) * e(2) - d(2) * e(1);
dot1 = d(1) * e(1) + d(2) * e(2);
if square
    a = angleOf(-dot1, cross1);
else
    a = angleOf(cross1, dot1);
end
a = a - pi * round(real(a) / pi);
end

function a = turnTo(d, e, target)
% The angle [rad] from d to e, anticlockwise, above the target [deg], within half a turn.
cross1 = d(1) * e(2) - d(2) * e(1);
dot1 = d(1) * e(1) + d(2) * e(2);
a = angleOf(cross1 * cosd(target) - dot1 * sind(target), dot1 * cosd(target) + cross1 * sind(target));
end

function a = angleOf(y, x)
% atan2 of numbers with a small imaginary part, which carries their derivative.
s = sign(real(y)) + (real(y) == 0);
if abs(real(y)) <= abs(real(x))
    a = atan(y / x) + s * pi * (real(x) < 0);
else
    a = s * pi / 2 - atan(x / y);
end
end
