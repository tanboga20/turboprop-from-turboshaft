function M = mount(P, L, res)
%MOUNT The bolts that hold the accessory gearbox to the reducer.
%   M = gbd.cad.agb.mount(P, L, res): P the part plan of the reducer, L gbd.cad.agb.layout, res
%   the result with res.agb, of which W, duties and mass.total are read. Lengths in mm in the
%   frame of the assembly. gbd.agb.run asks for them of every box it finds and refuses the ones
%   whose state is not 'ok'.
%
%   The bolts come from the side of the box away from the reducer, so that the whole box comes
%   off without being opened. A bolt goes
%     'through'   the box, in a column between its gears
%     'foot'      a foot of the wall next to the reducer, beside the box
%   into a boss of the reducer that ends in the plane of that wall. The places are those of a
%   5 mm grid, in front of the reducer those round its nose, that keep clear of everything
%   there: gears, shafts, bearing seats, pads, the accessories behind the bolt (they would cover
%   its head), the flanges, the bearing bosses of the reducer and the engine shaft; every boss
%   stands on the outline of the reducer. Of these the ones furthest apart are taken.
%
%   Number (six where there is room, up to twelve), thread (M8, M10, M12) and property class
%   (8.8, 10.9, 12.9; Rp0.2 and Rm of data/bolt_classes.csv, ISO 898-1) are chosen together: the
%   lightest bolts that hold, of two equal ones those of the lower class. They hold when
%     S = Rp0.2 As/F >= S_min                       the bolt at the load below
%     Rm As <= F_boss = pi d e (7/8) Re/sqrt(3)     the thread in the boss: the bolt breaks
%                                                   before it pulls the thread out
%   with e the length of thread in the boss, 2 d where the boss is deep enough, 7/8 the width of
%   a thread of the boss at its root over the pitch (the profile of ISO 68-1) and Re the yield
%   strength of the cast housing (rule boss_yield). A thread insert is wider than d and stays
%   out of the sum.
%
%   Load of a bolt: the box and its accessories at g_vertical (up and down, fore and aft) and at
%   g_side (NASA CR-135192, p. 188). Up, down and to the side they pull the box over about the
%   middle of the bolts, F = M r/sum(r^2); fore and aft all bolts pull alike, and the way of the
%   centre of mass from their middle adds the same tilt. An accessory whose mass is not known
%   counts with the most its pad may carry.
%
%   M has the fields
%     bolts     rows [x y]; kind, a cell of 'through' and 'foot'; R, the radius of the column or
%               the foot, and R_boss that of the boss on the reducer
%     class     'c8_8', 'c10_9' or 'c12_9', as gbd.calc.bolt.spec names it
%     thread, d, hole, tap   'M8', its nominal diameter, the hole in the box and the depth of
%               the hole in the boss
%     foot_t    thickness of a foot;  grip   1xN, the length each bolt clamps
%     long, in_boss   1xN, the length of each bolt and how much of it is in the boss
%     bolts_kg  mass of the bolts
%     As, Rp02, Rm   tensile stress area [mm²] and strengths [MPa] of the bolt
%     m_kg, arm_mm   mass and overhang of the box with its accessories
%     F, S, S_min    the largest bolt force [N], its yield safety and the least one asked for
%                    (rule stud_safety of the pads)
%     S_boss    F_boss/(Rm As), at least 1
%     state     'ok', 'weak' (S below S_min for every bolt), 'boss' (strong enough bolts, but
%               every one of them would pull the thread out of the boss) or 'none' (fewer than
%               three places); the last three with the bolts that come closest

B = res.agb;
r = gbd.agb.rules();
A = B.duties;
W = B.W;
STEP = 5;                                   % mm, the grid
CLASSES = {'c8_8', 'c10_9', 'c12_9'};
flange = gbd.cad.rule('housing_flange_width');
[T, ~, Cl] = gbd.calc.bolt.tables();
sizes = {'M8', 'M10', 'M12'};
M = struct('bolts', zeros(0, 2), 'kind', {{}}, 'R', [], 'R_boss', NaN, 'thread', '', 'class', '', 'd', NaN, 'hole', NaN, ...
    'tap', NaN, 'foot_t', 12, 'grip', [], 'long', [], 'in_boss', [], 'bolts_kg', NaN, 'm_kg', NaN, 'arm_mm', NaN, ...
    'F', NaN, 'S', NaN, 'S_min', r.stud_safety, 'S_boss', NaN, ...
    'As', NaN, 'Rp02', NaN, 'Rm', NaN, 'state', 'none');

% ---- mass and centre of the box with its accessories
S = L.shaft([L.shaft.acc] > 0);
m = B.mass.total;
C = L.circles;
centre = sum(C(:, 1:2) .* C(:, 3).^2, 1) / sum(C(:, 3).^2);
G = [m, centre, L.depth / 2 + L.wall];      % mass, x, y, overhang from the mounting plane
over = 0;
for x = S
    a = A(x.acc);
    mass = a.m;
    if isnan(mass)
        mass = 0;
        if ~isempty(a.pad) && ~isnan(a.pad.m_max_kg)
            mass = a.pad.m_max_kg;
        end
    end
    G(end + 1, :) = [mass, x.xy, x.pad.face + L.wall]; %#ok<AGROW>
    if ~isnan(a.M_over)
        over = over + a.M_over * (2 * x.pad.far - 1);
    end
end
M.m_kg = sum(G(:, 1));
cg = sum(G(:, 2:3) .* G(:, 1), 1) / M.m_kg;
M.arm_mm = abs(sum(G(:, 1) .* G(:, 4)) + 1000 * over / 9.80665) / M.m_kg;

site = gbd.agb.site(res);
Q = P.layout.cast.circles;
lo = min(Q(:, 1:2) - Q(:, 3) / 2, [], 1);
hi = max(Q(:, 1:2) + Q(:, 3) / 2, [], 1);
[X, Y] = meshgrid(STEP * (floor(lo(1) / STEP):ceil(hi(1) / STEP)), STEP * (floor(lo(2) / STEP):ceil(hi(2) / STEP)));
xy = [X(:), Y(:)];
if L.front                                  % 7 mm outside the nose, every 5 degrees
    a = (0:5:355).';
    xy = (P.layout.cast.zones(end, 3) / 2 + 7) * [cosd(a), sind(a)];
end
room = Inf;                                 % how deep a hole in the boss may go
if ~L.front
    room = abs(L.z_face) + gbd.cad.rule('housing_wall') - 1;
end
best = [Inf Inf Inf];
for k = 1:numel(sizes)
    row = T(T.size == sizes{k}, :);
    d = row.d;
    [bolts, kind, R, R_boss] = places(d, row.Dh_medium, row.dw_min / 2 + 4);
    if size(bolts, 1) < 3
        continue
    end
    order = spread(bolts);
    As = gbd.calc.bolt.thread(d, row.P).As;
    grip = repmat(M.foot_t, 1, numel(order));
    grip(strcmp(kind(order), 'through')) = L.depth + 2 * L.wall;
    long = arrayfun(@(g) boltLength(g + 2 * d, g + room - 1), grip);
    in_boss = long - grip;
    each = boltMass(d, long);
    boss = pi * d * min(in_boss, 2 * d) * 7 / 8 * r.boss_yield / sqrt(3);
    for n = min(6, numel(order)):min(12, numel(order))
        on = order(1:n);
        F = pull(bolts(on, :));
        for j = 1:numel(CLASSES)
            q = Cl(Cl.class == CLASSES{j} & d > Cl.d_lo & d <= Cl.d_hi, :);
            safe = q.Rp02 * As / F;
            out = min(boss(1:n)) / (q.Rm * As);
            state = 'ok';
            key = [0, sum(each(1:n)), j];
            if safe < r.stud_safety
                [state, key] = deal('weak', [2, -safe, j]);
            elseif out < 1
                [state, key] = deal('boss', [1, -out, j]);
            end
            if issortedrows([key; best]) && ~isequal(key, best)
                best = key;
                [M.state, M.class, M.F, M.S, M.S_boss, M.bolts_kg] = deal(state, CLASSES{j}, F, safe, out, sum(each(1:n)));
                [M.bolts, M.kind, M.R, M.R_boss] = deal(bolts(on, :), kind(on), R(on).', R_boss);
                [M.thread, M.d, M.hole, M.tap] = deal(sizes{k}, d, row.Dh_medium, max(in_boss(1:n)) + 1);
                [M.grip, M.long, M.in_boss] = deal(grip(1:n), long(1:n), in_boss(1:n));
                [M.As, M.Rp02, M.Rm] = deal(As, q.Rp02, q.Rm);
            end
        end
    end
end

    function [bolts, kind, R, R_boss] = places(d, hole, head)
        % The free places for bolts of the diameter d in such holes, with heads of this radius.
        R_boss = d / 2 + 6;
        if L.front                          % on the side of the nose it needs more to hold on to
            R_boss = d + 5;
        end
        R_col = hole / 2 + 5;
        far = @(c) hypot(xy(:, 1) - c(1), xy(:, 2) - c(2));
        ok = onReducer(xy, R_boss, d);
        for p = P.parts(startsWith({P.parts.id}, 'brg_'))
            for q = reshape(p.instances, 1, [])
                if ~L.front && q.t(3) < 0
                    ok = ok & far(q.t(1:2)) >= p.bearing.D / 2 + gbd.cad.rule('housing_wall') + R_boss + 2;
                end
            end
        end
        for c = site.keep(strcmp({site.keep.side}, L.take.side))
            if norm(c.xy - L.take.xy) > 1e-6
                ok = ok & far(c.xy) >= c.r + R_col;
            end
        end
        out = outlineOf(L.circles, xy);     % beyond the outline of the box
        for x1 = S(arrayfun(@(q) q.pad.far, S))
            ok = ok & far(x1.xy) >= max(A(x1.acc).D, x1.pad.f.outline) / 2 + head;
        end
        for x1 = S(arrayfun(@(q) ~q.pad.far, S))
            ok = ok & far(x1.xy) >= max(A(x1.acc).D, x1.pad.f.outline) / 2 + max(R_col, R_boss) + 2;
        end
        in = ok & out <= -R_col + L.wall;
        for g = W.gears
            in = in & far(W.shafts(g.shaft).xy) >= (g.z + 2) * g.mn / 2 + r.gap_tip + R_col;
        end
        for x1 = L.shaft
            D = x1.d;
            if ~isempty(x1.brg)
                D = max([x1.brg.D]);
            end
            in = in & far(x1.xy) >= D / 2 + hole / 2 + 5;
        end
        foot = ok & out >= flange + head & out <= 70 & ~L.front;
        for c = site.keep(strcmp({site.keep.side}, L.take.side))
            if norm(c.xy - L.take.xy) > 1e-6
                foot = foot & far(c.xy) >= c.r + out + 8;
            end
        end
        i = find(in | foot);
        bolts = xy(i, :);
        kind = repmat({'foot'}, 1, numel(i));
        kind(in(i)) = {'through'};
        R = repmat(R_col, numel(i), 1);
        R(foot(i)) = out(i(foot(i))) + 8;
    end

    function ok = onReducer(xy, R_boss, d_bolt)
        % Where a boss of this radius stands on the reducer: on its rear face, or against the
        % nose in front, with the whole thread outside the nose.
        zones = P.layout.cast.zones;
        if L.front
            off = hypot(xy(:, 1), xy(:, 2)) - zones(end, 3) / 2;    % not d: that is the bolt
            ok = off >= d_bolt / 2 + 1 & off <= R_boss - 4;
        else
            ok = outlineOf(P.layout.cast.circles, xy) <= -R_boss;
        end
    end

    function F = pull(xy)
        % The largest force in a bolt.
        g = 9.80665;
        mid = mean(xy, 1);
        v = xy - mid;
        [T2, U] = eig(v.' * v);             % the axes of the group of bolts
        I = max(diag(U).', 1e-9);
        q = v * T2;
        most = 0;
        for way = (0:15:345) * pi / 180     % up, down and to the side at their own shares
            gs = hypot(r.g_vertical * sin(way), r.g_side * cos(way));
            u = [r.g_side * cos(way), r.g_vertical * sin(way)] / gs;
            tilt = M.m_kg * g * gs * M.arm_mm * (u * T2);
            most = max(most, max(q * (tilt ./ I).'));
        end
        e = (cg - mid) * T2;
        axial = M.m_kg * g * r.g_vertical;
        F = max(most, max(axial / size(xy, 1) + q * (axial * e ./ I).'));
    end
end

function order = spread(xy)
% The rows of xy, first the two furthest apart, then always the one furthest from those taken.
D = hypot(xy(:, 1) - xy(:, 1).', xy(:, 2) - xy(:, 2).');
[~, k] = max(D(:));
[i, j] = ind2sub(size(D), k);
order = [i j];
near = min(D(:, order), [], 2);
while numel(order) < min(12, size(xy, 1)) && max(near) > 25
    [~, k] = max(near);
    order(end + 1) = k; %#ok<AGROW>
    near = min(near, D(:, k));
end
end

function d = outlineOf(C, xy)
% How far the points lie outside the outline about the circles C, below zero inside it.
a = (0:2:358) * pi / 180;
n = [cos(a); sin(a)];
d = max(xy * n - max(C(:, 1:2) * n + C(:, 3) / 2, [], 1), [], 2);
end
