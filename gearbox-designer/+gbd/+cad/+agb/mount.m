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
%   lightest bolts that hold and that friction keeps in their place (gbd.agb.slip), of two equal
%   ones those of the lower class; where none of them does both, the lightest that hold, and two
%   pins carry the force across. They hold when
%     S = Rp0.2 As/F >= S_min                       the bolt at the load below
%     Rm As <= F_boss = pi D l (7/8) Re/sqrt(3)     the thread in the boss: the bolt breaks
%                                                   before it pulls the thread out
%   Every hole has a steel wire insert, as the screws of the rings before the liners have
%   (gbd.cad.plan.linerHold): l is its length, the least of 1.5, 2, 2.5 and 3 d that holds, and
%   D = d + 1.299 P the thread of the casting round it. 7/8 is the width of a thread of the boss at
%   its root over the pitch (the profile of ISO 68-1) and Re the yield strength of the cast housing
%   (gbd.agb.boss). Where the bolts are strong enough and only the metal behind the plane of the
%   box is too thin for their inserts, M.lack says how much further the box has to stand off the
%   reducer; its bosses grow by that much (gbd.agb.run, B.standoff).
%
%   Two dowel pins (ISO 8734) always set the box in its place. They stand on places of the same
%   grid, with 1.5 d of metal about them, their bosses clear of those of the bolts, the two that
%   lie furthest apart. Where friction holds the box they have the usual diameter (rule
%   housing_dowel_d); where it does not they are the lightest that carry the whole force across
%   (gbd.agb.pins). Half of a pin is in each housing; its hole goes through the boss of the box
%   and 2 mm further into the boss of the reducer than the pin.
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
%     thread, d, P, hole   'M8', its nominal diameter, its pitch and the hole in the box
%     insert, bore, tap   length of the wire insert, diameter and depth of the tapped hole in the
%               boss (rule hold_runout for the end the tap does not cut)
%     foot_t    thickness of a foot;  grip   1xN, the length each bolt clamps
%     long, in_boss   1xN, the length of each bolt and how much of it is in the boss
%     bolts_kg  mass of the bolts
%     As, Rp02, Rm   tensile stress area [mm²] and strengths [MPa] of the bolt
%     m_kg, arm_mm   mass and overhang of the box with its accessories
%     F, S, S_min    the largest bolt force [N], its yield safety and the least one asked for
%                    (rule stud_safety of the pads)
%     S_boss    F_boss/(Rm As), at least 1
%     load      what acts across the joint, as gbd.agb.slip takes it;  slip, its answer
%     pins      the two pins: state ('locate' they only set the place, 'carry' they carry the
%               force across, 'none' no room for them), xy, kind and R as of the bolts, R_boss, d, l,
%               h the depth of the holes, t the thickness of the boss of the box, kg the mass of
%               one pin and load the answer of gbd.agb.pins
%     lack      0, or the least depth [mm] that is missing in the bosses of the reducer for bolts
%               or pins that hold; NaN when no insert up to 3 d would do
%     state     'ok', 'weak' (S below S_min for every bolt), 'boss' (strong enough bolts, but
%               every one of them would pull the thread out of the boss) or 'none' (fewer than
%               three places); the last three with the bolts that come closest

B = res.agb;
r = gbd.agb.rules();
A = B.duties;
W = B.W;
STEP = 5;                                   % mm, the grid
CLASSES = {'c8_8', 'c10_9', 'c12_9'};
INSERTS = [1.5 2 2.5 3];                    % times d
flange = gbd.cad.rule('housing_flange_width');
[T, ~, Cl] = gbd.calc.bolt.tables();
sizes = {'M8', 'M10', 'M12'};
M = struct('bolts', zeros(0, 2), 'kind', {{}}, 'R', [], 'R_boss', NaN, 'thread', '', 'class', '', 'd', NaN, 'P', NaN, 'hole', NaN, ...
    'insert', NaN, 'bore', NaN, 'tap', NaN, 'foot_t', 12, 'grip', [], 'long', [], 'in_boss', [], 'bolts_kg', NaN, 'm_kg', NaN, 'arm_mm', NaN, ...
    'F', NaN, 'S', NaN, 'S_min', r.stud_safety, 'S_boss', NaN, 'lack', NaN, 'load', [], 'slip', [], ...
    'As', NaN, 'Rp02', NaN, 'Rm', NaN, 'state', 'none', 'pins', noPins());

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

on = unique([W.gears([W.gears.shaft] == 1).plane]);
M.load = struct('F_R', B.push.F_lim, 'T', W.shafts(1).T_lim, 'xy', L.take.xy, 'a_R', L.wall + max(B.planes.x(on)), 'cg', cg, ...
    'cast', gbd.agb.boss(gbd.mat.of(res.R.in, 'housing')));

site = gbd.agb.site(res);
Q = P.layout.cast.circles;
lo = min(Q(:, 1:2) - Q(:, 3) / 2, [], 1);
hi = max(Q(:, 1:2) + Q(:, 3) / 2, [], 1);
stand = standOf(P, L);                      % what the bosses in front stand on: the nose, or the collar round it
side = P.layout.cast.zones(end, 3);
if ~isempty(stand)
    side = stand.D(2);
end
[X, Y] = meshgrid(STEP * (floor(lo(1) / STEP):ceil(hi(1) / STEP)), STEP * (floor(lo(2) / STEP):ceil(hi(2) / STEP)));
xy = [X(:), Y(:)];
own = 0;                                    % tip radius of the gears on the take-off
if L.front
    own = max(([W.gears([W.gears.shaft] == 1).z] + 2) .* [W.gears([W.gears.shaft] == 1).mn]) / 2;
end
room = Inf;                                 % how deep a hole in the boss may go
if ~L.front
    room = abs(L.z_face) + P.layout.cast.thick.rear - 1;
end
best = [Inf Inf Inf];
lack = NaN;
hold = struct('key', {}, 'M', {});          % the bolts that hold
for k = 1:numel(sizes)
    row = T(T.size == sizes{k}, :);
    d = row.d;
    R_boss = d / 2 + 6;
    R_col = row.Dh_medium / 2 + 5;
    if L.front                              % on the side of the nose it needs more to hold on to
        [xy, away] = nose(7, R_col);
        R_boss = max(d + 5, away + 4);
    end
    [bolts, kind, R] = places(xy, d, row.Dh_medium, row.dw_min / 2 + 4, R_col, R_boss, true);
    if size(bolts, 1) < 3
        continue
    end
    order = spread(bolts, 2 * R_boss);
    if numel(order) < 3                     % two hold against no tilt about their own line
        continue
    end
    As = gbd.calc.bolt.thread(d, row.P).As;
    grip = repmat(M.foot_t, 1, numel(order));
    grip(strcmp(kind(order), 'through')) = L.depth + 2 * L.wall;
    bore = d + 1.299 * row.P;
    past = gbd.cad.rule('hold_runout') * row.P;
    shear = pi * bore * 7 / 8 * M.load.cast.yield / sqrt(3); % N per mm of insert
    for j = 1:numel(CLASSES)
        cls = Cl(Cl.class == CLASSES{j} & d > Cl.d_lo & d <= Cl.d_hi, :);
        holds = shear * INSERTS * d / (cls.Rm * As);
        l = INSERTS(min([find(holds >= 1, 1), numel(INSERTS)])) * d;
        long = arrayfun(@(g) gbd.cad.plan.boltLength(g + l, g + room - past), grip);
        in_boss = long - grip;
        each = boltMass(d, long);
        for n = min(6, numel(order)):min(12, numel(order))
            on = order(1:n);
            F = pull(bolts(on, :));
            safe = cls.Rp02 * As / F;
            out = shear * l / (cls.Rm * As);
            short = min(in_boss(1:n)) / l;          % below 1 the insert does not fit in
            if short < 1 - 1e-9
                out = min(out, short);
            end
            state = 'ok';
            key = [0, sum(each(1:n)), j];
            N = M;
            [N.class, N.F, N.S, N.S_boss, N.bolts_kg] = deal(CLASSES{j}, F, safe, out, sum(each(1:n)));
            [N.bolts, N.kind, N.R, N.R_boss] = deal(bolts(on, :), kind(on), R(on).', R_boss);
            [N.thread, N.d, N.P, N.hole] = deal(sizes{k}, d, row.P, row.Dh_medium);
            [N.insert, N.bore, N.tap] = deal(l, bore, max(in_boss(1:n)) + past);
            [N.grip, N.long, N.in_boss] = deal(grip(1:n), long(1:n), in_boss(1:n));
            [N.As, N.Rp02, N.Rm] = deal(As, cls.Rp02, cls.Rm);
            N.slip = gbd.agb.slip(N, M.load);
            held = N.slip.S >= N.slip.S_min && N.slip.S_cut >= N.slip.S_cut_min;
            if safe < r.stud_safety || ~held && N.slip.F_0 < N.slip.F_A     % the joint would open
                [state, key] = deal('weak', [2, -safe, j]);
            elseif out < 1
                [state, key] = deal('boss', [1, -out, j]);
                if holds(end) >= 1
                    lack = min(lack, max(arrayfun(@(g) gbd.cad.plan.boltLength(g + l) - g, grip(1:n))) + past - room);
                end
            else
                key(1) = ~held / 2;
                N.state = 'ok';
                hold(end + 1) = struct('key', key, 'M', N); %#ok<AGROW>
            end
            key = round(key, 6);
            if issortedrows([key; best]) && ~isequal(key, best)
                best = key;
                M = N;
                M.state = state;
            end
        end
    end
end

M.lack = lack;
if strcmp(M.state, 'ok')                    % the first of them that leaves room for the pins
    M.lack = 0;
    [~, o] = sortrows(round(vertcat(hold.key), 6));
    [free, need] = deal({}, NaN);
    for h = hold(o)
        [two, more] = pinsFor(h.M, h.key(1) > 0);
        need = min(need, more);
        if ~strcmp(two.state, 'none')
            M = h.M;
            [M.pins, M.lack] = deal(two, 0);
            return
        end
    end
    if ~isnan(need)
        M.lack = need;
    end
end

    function [pins, miss] = pinsFor(N, carry)
        % The two pins beside the bolts N, and the depth missing for them where that is all.
        % Lengths that are sold: ISO 8734:1997, Table 1; none longer than 3 d.
        [pins, miss] = deal(noPins(), NaN);
        sold = [14 16 18 20 22 24 26 28 30 32 35 40 45 50 55 60];
        shortest = [6 14; 8 18; 10 22; 12 26; 16 40; 20 50];
        usual = gbd.cad.rule('housing_dowel_d');
        for k1 = find(shortest(:, 1).' >= usual & (carry | shortest(:, 1).' == usual))
            D = shortest(k1, 1);
            if numel(free) < k1 || isempty(free{k1})
                free{k1} = pinPlaces(D);
            end
            f = free{k1};
            far = min(hypot(f.xy(:, 1) - N.bolts(:, 1).', f.xy(:, 2) - N.bolts(:, 2).'), [], 2);
            pair = find(far >= f.R_boss + N.R_boss - 1e-9);
            if numel(pair) < 2
                continue
            end
            pair = pair(spread(f.xy(pair, :), Inf));
            if norm(diff(f.xy(pair, :))) < 2 * f.R_boss
                continue
            end
            for long1 = sold(sold >= shortest(k1, 2) & sold <= 3 * D & (carry | sold == 3 * D))
                w = gbd.agb.pins(N, N.load, f.xy(pair, :), D, long1);
                if carry && (w.S < w.S_min || w.S_c < w.S_c_min)
                    continue
                end
                deep = long1 / 2 + 2;
                kg = pi / 4 * D^2 * long1 * gbd.cad.material('carb_steel').rho;
                if deep > room + 1e-9
                    miss = min(miss, deep - room);
                elseif strcmp(pins.state, 'none') || kg < pins.kg
                    ways = {'locate', 'carry'};
                    pins = struct('state', ways{1 + carry}, 'xy', f.xy(pair, :), 'kind', {f.kind(pair)}, ...
                        'R', f.R(pair).', 'R_boss', f.R_boss, 'd', D, 'l', long1, 'h', deep, ...
                        't', max(N.foot_t, deep), 'kg', kg, 'load', w);
                end
            end
        end
    end

    function f = pinPlaces(d)
        % The free places for pins of the diameter d.
        at = xy;
        f = struct('R_boss', 1.5 * d);
        if L.front
            [at, off] = nose(max(7, d / 2 + 2), 1.5 * d);
            f.R_boss = max(1.5 * d, off + 4);
        end
        [f.xy, f.kind, f.R] = places(at, d, d, d / 2 + 2, 1.5 * d, f.R_boss, false);
        f.R = max(f.R, 1.5 * d);
    end

    function [at, off] = nose(off, R_col)
        % Places every 5 degrees so far outside the nose of the reducer, or further out where the
        % columns of the radius R_col would touch the gears on the take-off.
        w = (0:5:355).';
        off = max(off, own + r.gap_tip + R_col - side / 2);
        at = (side / 2 + off) * [cosd(w), sind(w)];
    end

    function [bolts, kind, R] = places(xy, d, hole, head, R_col, R_boss, behind)
        % Which of the places xy are free for bolts or pins of the diameter d in such holes, with
        % heads of this radius, R_col the radius of a column in the box and R_boss that of a boss
        % on the reducer; behind when something has to come in from behind the box.
        far = @(c) hypot(xy(:, 1) - c(1), xy(:, 2) - c(2));
        ok = onReducer(xy, R_boss, d);
        for p = P.parts(startsWith({P.parts.id}, 'brg_'))
            for q = reshape(p.instances, 1, [])
                if ~L.front && q.t(3) < 0
                    [boss_t, bossZone] = gbd.cad.plan.bossWall(P.layout.cast, q.t(1:2), q.t(3));
                    boss_t = max(boss_t, P.layout.cast.thick.(bossZone));
                    ok = ok & far(q.t(1:2)) >= p.bearing.D / 2 + boss_t + R_boss + 2 - 1e-9;
                end
            end
        end
        for q = [P.layout.liners.hold]      % the rings before the liners
            if ~L.front && q.side < 0
                ok = ok & far(q.xy) >= q.pad.D / 2 + R_boss + 2;
            end
        end
        for c = site.keep(strcmp({site.keep.side}, L.take.side))
            if norm(c.xy - L.take.xy) > 1e-6
                ok = ok & far(c.xy) >= c.r + R_col - 1e-9;
            end
        end
        out = outlineOf(L.circles, xy);     % beyond the outline of the box
        for x1 = S(arrayfun(@(q) q.pad.far & behind, S))
            ok = ok & far(x1.xy) >= max(A(x1.acc).D, x1.pad.f.outline) / 2 + head - 1e-9;
        end
        for x1 = S(arrayfun(@(q) ~q.pad.far, S))
            ok = ok & far(x1.xy) >= max(A(x1.acc).D, x1.pad.f.outline) / 2 + max(R_col, R_boss) + 2 - 1e-9;
        end
        in = ok & out <= -R_col + L.wall + 1e-9;
        for g = W.gears
            in = in & far(W.shafts(g.shaft).xy) >= (g.z + 2) * g.mn / 2 + r.gap_tip + R_col - 1e-9;
        end
        for x1 = L.shaft
            D = x1.d;
            if ~isempty(x1.brg)
                D = max([x1.brg.D]);
            end
            in = in & far(x1.xy) >= D / 2 + hole / 2 + 5 - 1e-9;
        end
        foot = ok & out >= flange + head - 1e-9 & out <= 70 + 1e-9 & ~L.front;
        for c = site.keep(strcmp({site.keep.side}, L.take.side))
            if norm(c.xy - L.take.xy) > 1e-6
                foot = foot & far(c.xy) >= c.r + out + 8 - 1e-9;
            end
        end
        for c = site.bosses(site.bosses(:, 4) < L.z_face, :).'  % those that reach past the feet
            foot = foot & far(c(1:2).') >= c(3) / 2 + out + 8 - 1e-9;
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
        if L.front
            off = hypot(xy(:, 1), xy(:, 2)) - side / 2;     % not d: that is the bolt
            ok = off >= d_bolt / 2 + 1 - 1e-9 & off <= R_boss - 4 + 1e-9;
        else
            ok = outlineOf(P.layout.cast.circles, xy) <= -R_boss + 1e-9;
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

function order = spread(xy, apart)
% The rows of xy, first the two furthest apart, then always the one furthest from those taken, as
% long as it stands further than apart from them: their bosses do not overlap. Rounded, so that
% of places equally far apart the first is taken on every machine.
D = round(hypot(xy(:, 1) - xy(:, 1).', xy(:, 2) - xy(:, 2).'), 6);
[~, k] = max(D(:));
[i, j] = ind2sub(size(D), k);
order = [i j];
near = min(D(:, order), [], 2);
while numel(order) < min(12, size(xy, 1)) && max(near) > apart + 1e-6
    [~, k] = max(near);
    order(end + 1) = k; %#ok<AGROW>
    near = min(near, D(:, k));
end
end

function p = noPins()
p = struct('state', 'none', 'xy', zeros(0, 2), 'kind', {{}}, 'R', [], 'R_boss', NaN, 'd', NaN, 'l', NaN, ...
    'h', NaN, 't', NaN, 'kg', NaN, 'load', []);
end

function d = outlineOf(C, xy)
% How far the points lie outside the outline about the circles C, below zero inside it.
a = (0:2:358) * pi / 180;
n = [cos(a); sin(a)];
d = max(xy * n - max(C(:, 1:2) * n + C(:, 3) / 2, [], 1), [], 2);
end
