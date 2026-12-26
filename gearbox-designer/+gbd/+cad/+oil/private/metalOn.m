function [t, on, len] = metalOn(features, A, u, L)
%METALON Where parallel lines run through the metal of a planned part.
%   [t, on, len] = metalOn(features, A, u, L): features of a part (gbd.cad.newPart), carried
%   out one after the other; A nx3, the start of each line [x y z] in the frame of the part, u
%   the unit vector 1x3 they all follow, L their length. Lengths in mm.
%     t     nx(m+1), the distances from the start at which a line may enter or leave, rising
%           from 0 to L
%     on    nxm logical, whether the piece between two of them lies in metal
%     len   nx1, the length in metal
%   Exact along the lines: every line is cut where it meets a face of a feature, and the
%   middle of each piece tells whether it is metal. Turned profiles ('Shaft') take straight
%   edges, pads and pockets lines and arcs; also gussets, 'Rod', 'Drill' and the patterns of
%   these.
%   Tooth spaces are left out: a gear counts as solid up to its tips.

persistent last flat_ box
if isempty(last) || ~isequaln(last, features)      % a wall is asked for many lines in turn
    [last, flat_] = deal(features, flat(features));
    box = cell2mat(cellfun(@boxOf, flat_(:), 'UniformOutput', false));
end
[F, lim] = deal(flat_, box);
n = size(A, 1);
ends = [A; A + L * u];
if ~isempty(F)                             % the features no line comes near
    F = F(all(min(ends, [], 1) <= lim(:, 4:6) & max(ends, [], 1) >= lim(:, 1:3), 2));
end
cut = cell(1, numel(F));
near = true(1, numel(F));
for k = 1:numel(F)
    c = cutsOf(F{k}, A, u);
    c(~(c > 0 & c < L)) = NaN;
    c = c(:, any(~isnan(c), 1));
    near(k) = ~isempty(c) || any(inside(F{k}, A + 0.5 * L * u));
    cut{k} = c;
end
F = F(near);                               % the others hold no part of any line
t = sort([zeros(n, 1), cut{:}, repmat(L, n, 1)], 2);       % NaN last
t = t(:, any(~isnan(t), 1));
t(isnan(t)) = L;
m = (t(:, 1:end - 1) + t(:, 2:end)) / 2;
X = repmat(A, size(m, 2), 1) + m(:) * u;
on = false(size(X, 1), 1);
for k = 1:numel(F)
    if F{k}.adds
        on = on | inside(F{k}, X);
    else
        on = on & ~inside(F{k}, X);
    end
end
on = reshape(on, size(m));
% a piece without length, between two faces in one place, goes with its neighbour
none = diff(t, 1, 2) < 1e-7;
for k = 2:size(on, 2)
    on(none(:, k), k) = on(none(:, k), k - 1);
end
for k = size(on, 2) - 1:-1:1
    lead = all(none(:, 1:k), 2);
    on(lead, k) = on(lead, k + 1);
end
len = sum(diff(t, 1, 2) .* on, 2);
end

function F = flat(features)
% The features as a cell of bodies with adds (true for metal), patterns written out.
F = {};
for f = reshape(features, 1, [])
    a = f.args;
    switch f.type
        case 'Shaft'
            F{end + 1} = struct('type', 'turned', 'adds', true, 'a', a, 'turn', 0); %#ok<AGROW>
        case {'Pad', 'Pocket'}
            if isfield(a, 'angle')
                F{end + 1} = struct('type', 'gusset', 'adds', strcmp(f.type, 'Pad'), 'a', a, 'turn', 0); %#ok<AGROW>
            elseif ~isfield(a, 'points')
                F{end + 1} = struct('type', 'prism', 'adds', strcmp(f.type, 'Pad'), 'a', a, 'turn', 0); %#ok<AGROW>
            end
        case {'Rod', 'Drill'}
            F{end + 1} = struct('type', 'rod', 'adds', strcmp(f.type, 'Rod'), 'a', a, 'turn', 0); %#ok<AGROW>
        case 'CircPattern'
            g = features(strcmp({features.name}, a.of));
            if isfield(a, 'step') && isscalar(g) && any(strcmp(g.type, {'Pad', 'Pocket'})) && ~isfield(g.args, 'points')
                for k = 1:f.count - 1
                    F{end + 1} = struct('type', 'prism', 'adds', strcmp(g.type, 'Pad'), 'a', g.args, 'turn', k * a.step); %#ok<AGROW>
                end
            end
    end
end
end

function b = boxOf(f)
% The box [x y z x y z] a feature lies in; without a limit across where it is not known.
a = f.a;
far = [Inf, Inf];
switch f.type
    case 'turned'
        p = pointsOf(a.profile);
        far = max(abs(p(:, 1))) * [1 1];
        z = [min(p(:, 2)), max(p(:, 2))];
    case 'prism'
        z = [min(a.z0, a.z1), max(a.z0, a.z1)];
        p = zeros(1, 2);
        if isfield(a, 'outline') && ~isempty(a.outline)
            p = pointsOf(a.outline);
        end
        if isfield(a, 'circles') && ~isempty(a.circles)
            p = [p; a.circles(:, 1:2) + a.circles(:, 3) / 2; a.circles(:, 1:2) - a.circles(:, 3) / 2];
        end
        far = max(hypot(p(:, 1), p(:, 2))) * [1 1];
        if f.turn == 0
            b = [min(p, [], 1), z(1), max(p, [], 1), z(2)] + 1e-6 * [-1 -1 -1 1 1 1];
            return
        end
    case 'gusset'
        z = [min(a.z0, a.z1), max(a.z0, a.z1)];
    case 'rod'
        p = [a.from; a.to];
        b = [min(p, [], 1) - a.d / 2, max(p, [], 1) + a.d / 2] + 1e-6 * [-1 -1 -1 1 1 1];
        return
end
b = [-far, z(1), far, z(2)] + 1e-6 * [-1 -1 -1 1 1 1];
end

function p = pointsOf(seg)
% Points whose box holds the edges: their ends, and the whole circle of an arc.
p = vertcat(seg.p);
for e = seg(strcmp({seg.type}, 'arc'))
    R = norm(e.p(1, :) - e.c);
    p = [p; e.c + R; e.c - R]; %#ok<AGROW>
end
end

function X = turned_(X, by)
% Rows [x y z] turned back about Z by the angle by [deg].
if by ~= 0
    X = X * [cosd(by), -sind(by), 0; sind(by), cosd(by), 0; 0 0 1];
end
end

function c = cutsOf(f, A, u)
% The distances at which each line meets the faces of a body, NaN where it does not. Faces
% count beyond their edges: a cut too many does no harm.
A = turned_(A, f.turn);
u = turned_(u, f.turn);
a = f.a;
switch f.type
    case 'turned'
        c = zeros(size(A, 1), 0);
        uu = u(1:2) * u(1:2).';
        b = A(:, 1:2) * u(1:2).';
        r2 = sum(A(:, 1:2).^2, 2);
        for e = reshape(a.profile, 1, [])
            [r, z] = deal(e.p(:, 1), e.p(:, 2));
            if abs(diff(z)) < 1e-9
                c = [c, plane(A(:, 3), u(3), z(1))]; %#ok<AGROW>
            else
                s = diff(r) / diff(z);                     % r(z) = r1 + s (z - z1)
                w = r(1) + s * (A(:, 3) - z(1));
                c = [c, square(uu - s^2 * u(3)^2, b - s * u(3) * w, r2 - w.^2)]; %#ok<AGROW>
            end
        end
    case 'prism'
        c = [plane(A(:, 3), u(3), a.z0), plane(A(:, 3), u(3), a.z1)];
        uu = u(1:2) * u(1:2).';
        if uu < 1e-18
            return
        end
        list = zeros(0, 3);
        if isfield(a, 'circles') && ~isempty(a.circles)
            list = a.circles;
        end
        if isfield(a, 'outline')
            for e = reshape(a.outline, 1, [])
                if strcmp(e.type, 'arc')
                    list(end + 1, :) = [e.c, 2 * norm(e.p(1, :) - e.c)]; %#ok<AGROW>
                else
                    d = diff(e.p);
                    m = [d(2); -d(1)];
                    c = [c, plane(A(:, 1:2) * m, u(1:2) * m, e.p(1, :) * m)]; %#ok<AGROW>
                end
            end
        end
        for q = list.'
            w = A(:, 1:2) - q(1:2).';
            c = [c, square(uu, w * u(1:2).', sum(w.^2, 2) - q(3)^2 / 4)]; %#ok<AGROW>
        end
    case 'gusset'
        [e, s, n, at] = planesOf(a);
        c = [plane(A(:, 3), u(3), a.z0), plane(A(:, 3), u(3), a.z1), plane(A * s, u * s, a.t / 2), ...
            plane(A * s, u * s, -a.t / 2), plane(A * e, u * e, a.r(1)), plane(A * n, u * n, at)];
    case 'rod'
        v = a.to - a.from;
        v = v / norm(v);
        w = A - a.from;
        c = [plane(w * v.', u * v.', 0), plane(w * v.', u * v.', norm(a.to - a.from))];
        p = u - (u * v.') * v;
        w = w - (w * v.') * v;
        c = [c, square(p * p.', w * p.', sum(w.^2, 2) - a.d^2 / 4)];
end
end

function t = plane(x, u, at)
% Where x + t u reaches the height at.
t = NaN(numel(x), 1);
if abs(u) > 1e-12
    t = (at - x) / u;
end
end

function t = square(a, b, c)
% The roots of a t² + 2 b t + c.
t = NaN(numel(c), 2);
if abs(a) < 1e-14
    k = abs(b) > 1e-14;
    t(k, 1) = -c(k) ./ (2 * b(k));
    return
end
D = b.^2 - a * c;
k = D > 0;
t(k, :) = [-b(k) - sqrt(D(k)), -b(k) + sqrt(D(k))] / a;
end

function in = inside(f, X)
% Which points lie in a body.
X = turned_(X, f.turn);
a = f.a;
switch f.type
    case 'turned'
        in = within(a.profile, [hypot(X(:, 1), X(:, 2)), X(:, 3)]);
    case 'prism'
        in = false(size(X, 1), 1);
        z = X(:, 3) > a.z0 & X(:, 3) < a.z1;
        if ~any(z)
            return
        end
        if isfield(a, 'outline') && ~isempty(a.outline)
            in(z) = within(a.outline, X(z, 1:2));
        end
        if isfield(a, 'circles')
            for c = a.circles.'
                in = in | (z & (X(:, 1) - c(1)).^2 + (X(:, 2) - c(2)).^2 < c(3)^2 / 4);
            end
        end
    case 'gusset'
        [e, s, n, at] = planesOf(a);
        in = X(:, 3) > a.z0 & X(:, 3) < a.z1 & abs(X * s) < a.t / 2 & X * e > a.r(1) & X * n < at;
    case 'rod'
        v = a.to - a.from;
        L = norm(v);
        w = X - a.from;
        s = w * v.' / L;
        in = s > 0 & s < L & sum(w.^2, 2) - s.^2 < a.d^2 / 4;
end
end

function [e, s, n, at] = planesOf(a)
% The directions of a gusset (gbd.cad.part.gussetAt), out from the axis and across its plane,
% and its sloping edge: the points x with x n = at.
e = [cosd(a.angle); sind(a.angle); 0];
s = [-e(2); e(1); 0];
k = (a.r(3) - a.r(2)) / (a.z(2) - a.z(1));
n = e - [0; 0; k];
at = a.r(2) - k * a.z(1);
end

function in = within(seg, X)
% Points inside a closed path of lines and arcs: inside the polygon of its corners, turned
% round for every arc between whose chord and curve the point lies.
in = false(size(X, 1), 1);
for e = reshape(seg, 1, [])
    [p, q] = deal(e.p(1, :), e.p(2, :));
    if p(2) ~= q(2)
        k = (p(2) > X(:, 2)) ~= (q(2) > X(:, 2));
        in = xor(in, k & X(:, 1) < p(1) + (X(:, 2) - p(2)) * (q(1) - p(1)) / (q(2) - p(2)));
    end
    if strcmp(e.type, 'arc')
        round_ = sum((X - e.c).^2, 2) < sum((p - e.c).^2);
        if norm(q - p) > 1e-9 * norm(p - e.c)
            side = (q(1) - p(1)) * (X(:, 2) - p(2)) - (q(2) - p(2)) * (X(:, 1) - p(1));
            round_ = round_ & side * (1 - 2 * e.ccw) > 0;
        end
        in = xor(in, round_);
    end
end
end
