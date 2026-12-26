function in = partHolds(p, X, depth)
%PARTHOLDS Which points lie inside a planned part, at least depth [mm] under its skin.
%   in = partHolds(p, X, depth): p a part of the part plan or of gbd.cad.oil.parts, X rows
%   [x y z] in its own frame. The features are carried out one after the other: turned
%   profiles, pads, pockets and their patterns, tubes, ribs and drillings. Teeth count as solid up
%   to the tip circle. The depth is held to every single feature.
%
%   Shared helper of the tests (not a test itself).

in = false(size(X, 1), 1);
made = struct();
for f = p.features
    a = f.args;
    switch f.type
        case {'Shaft', 'Rib', 'Pad', 'Rod'}
            made.(f.name) = f;
            in = in | hit(f, X, depth, 0);
        case {'Pocket', 'Slot', 'Drill'}
            made.(f.name) = f;
            if ~isfield(a, 'points')                       % a tooth space counts as solid
                in = in & ~hit(f, X, -depth, 0);
            end
        case 'CircPattern'
            g = made_(made, a.of);
            if isempty(g)
                continue
            end
            for k = 1:f.count - 1
                if strcmp(g.type, 'Pad')
                    in = in | hit(g, X, depth, k * a.step);
                else
                    in = in & ~hit(g, X, -depth, k * a.step);
                end
            end
    end
end
end

function g = made_(made, name)
g = [];
if isfield(made, name) && ~isfield(made.(name).args, 'points')
    g = made.(name);
end
end

function in = hit(f, X, d, turn)
% Points in the body of one feature made smaller by d all round (larger for d < 0).
a = f.args;
X = X * [cosd(turn), -sind(turn), 0; sind(turn), cosd(turn), 0; 0 0 1];
switch f.type
    case 'Shaft'
        rz = [hypot(X(:, 1), X(:, 2)), X(:, 3)];
        in = inside(outline(a.profile), rz, d);
        in(rz(:, 1) < 1e-9 & min(arrayfun(@(e) min(e.p(:, 1)), a.profile)) > 0) = false;
    case {'Pad', 'Pocket'}
        in = false(size(X, 1), 1);
        if isfield(a, 'angle')                             % a gusset between a nose and its wall
            u = [X(:, 1) * cosd(a.angle) + X(:, 2) * sind(a.angle), X(:, 3)];
            side = X(:, 2) * cosd(a.angle) - X(:, 1) * sind(a.angle);
            in = abs(side) < a.t / 2 - d & inside([a.r(1) a.z(1); a.r(2) a.z(1); a.r(3) a.z(2); a.r(1) a.z(2)], u, d);
            return
        end
        z = X(:, 3) > a.z0 + d & X(:, 3) < a.z1 - d;
        if isfield(a, 'outline') && ~isempty(a.outline)
            in = z & inside(outline(a.outline), X(:, 1:2), d);
        end
        if isfield(a, 'circles')
            for c = a.circles.'
                in = in | (z & hypot(X(:, 1) - c(1), X(:, 2) - c(2)) < c(3) / 2 - d);
            end
        end
    case {'Rib', 'Slot'}
        L = oilLine(a.path, a.r, 1);
        best = Inf(size(X, 1), 1);
        for k = 1:size(L, 1) - 1
            best = min(best, toPiece(X, L(k, :), L(k + 1, :)));
        end
        % its ends are flat
        u = L(2, :) - L(1, :);
        v = L(end, :) - L(end - 1, :);
        in = best < a.d / 2 - d ...
            & ((X - L(1, :)) * u.' / norm(u) > d | vecnorm(X - L(1, :), 2, 2) > a.d) ...
            & ((X - L(end, :)) * v.' / norm(v) < -d | vecnorm(X - L(end, :), 2, 2) > a.d);
    case {'Drill', 'Rod'}
        u = a.to - a.from;
        L = norm(u);
        s = (X - a.from) * u.' / L;
        in = s > d & s < L - d & toPiece(X, a.from, a.to) < a.d / 2 - d;
end
end

function in = inside(q, X, d)
% Points inside a polygon and at least d from its edges (or no more than -d outside).
in = inpolygon(X(:, 1), X(:, 2), q(:, 1), q(:, 2));
if d == 0
    return
end
near = Inf(size(X, 1), 1);
for k = 1:size(q, 1)
    near = min(near, toPiece([X, zeros(size(X, 1), 1)], [q(k, :), 0], [q(mod(k, size(q, 1)) + 1, :), 0]));
end
if d > 0
    in = in & near > d;
else
    in = in | near < -d;
end
end

function g = toPiece(X, a, b)
u = b - a;
t = zeros(size(X, 1), 1);
if any(u)
    t = min(max((X - a) * u.' / (u * u.'), 0), 1);
end
g = vecnorm(X - a - t * u, 2, 2);
end

function xy = outline(seg)
xy = zeros(0, 2);
for e = reshape(seg, 1, [])
    xy(end + 1, :) = e.p(1, :); %#ok<AGROW>
    if strcmp(e.type, 'arc')
        v = e.p - e.c;
        t = atan2d(v(:, 2), v(:, 1));
        sense = 2 * e.ccw - 1;
        turn = mod(sense * diff(t), 360);
        turn = turn + 360 * (turn < 1e-9);
        t = t(1) + sense * (1:floor(turn)).';
        xy = [xy; e.c + hypot(v(1, 1), v(1, 2)) * [cosd(t), sind(t)]]; %#ok<AGROW>
    end
end
end
