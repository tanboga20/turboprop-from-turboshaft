function [W, why] = place(p, Y, t, A, in, opt)
%PLACE Places the shafts of an accessory train: every gear in mesh, nothing touching.
%   [W, why] = gbd.agb.place(p, Y, t, A, in)
%   [W, why] = gbd.agb.place(p, Y, t, A, in, opt)
%
%   p is one speed plan, a struct with the rows host, zd, m, at, z, n, nd of
%   gbd.agb.speedPlans. t is its take-off, one of those of Y = gbd.agb.site(res), A the
%   accessories (gbd.agb.duties), in the inputs of the design. Fields of opt:
%     beam      how many layouts go on after each accessory, 10
%     d_shaft   1xK, D_seat 1xK   shafts and bearings that are known already [mm]; else (0) the
%               smallest that carry the torque and whose bearings have an oil film at their speed
%               (private/seats)
%     idler     Kx2 least shaft and bearings [d D] of the idler before each accessory [mm], 0
%     drive     [d D] least diameter of the drive shaft and of its bearings [mm], [0 0]
%     R_max_mm  largest radius of the accessories about the propeller axis, [] for none
%     flat      [kg/mm] what a millimetre counts by which the box or an accessory reaches further
%               from the propeller axis than the reducer does, 0: with it flatter layouts come
%               before slightly lighter ones
%     rotation  how the engine output shaft turns seen from behind: 'cw', 'ccw' or '' when it
%               is not known. The accessories that ask for a direction then have to agree with
%               each other
%
%   The accessories are placed one after the other, those of the first plane first, in it
%   those with the largest gear first. Each one meshes with the drive gear of its plane or
%   with another gear that stands there already: all of them have the same pitch line speed.
%   The places tried are those every 10 degrees about that gear and those at which the new
%   gear just clears something else. An idler can stand between the two: it gives distance and
%   turns the direction of rotation back. Its size is one of eight from teeth_second_min on, or
%   the smallest one whose shaft just passes beside a larger gear on the shaft that drives it, or
%   the smallest one with room for its shaft inside the teeth. A large idler turns slowly: in
%   thin hot oil it then needs a thicker shaft with larger bearings than a small one.
%   After each accessory the lightest layouts go on (opt.beam). The order is fixed and nothing
%   is random, so the same plan always gives the same layout.
%
%   What has to stay clear (gbd.agb.rules):
%     gears of one plane that do not mesh: gap_tip between their tips
%     a shaft beside a gear of another plane: gap_tip, since every shaft runs through the box
%     two bearing seats: gap_seat of metal between them
%     accessories on one face: gap_unit between them, and to the keep-out circles
%     the engine shaft and the bosses of the reducer: gap_wall and the wall of the box
%     the engine shaft: the whole outline of the box with its joint flange, unless the box is
%     driven from that shaft
%
%   W is a struct with the fields (lengths in mm, places in the frame of gbd.agb.site)
%     shafts    struct array: name ('drive', the id of an accessory or 'idler_<j>'), acc (its
%               number in A, 0 for none), xy, n [rpm], rot (+1 turns with the engine output
%               shaft), T, T_lim [N·m], d, D_seat (the sizes it was placed with), side (+1
%               for an accessory that faces the rear, -1 the front, 0 for none)
%     gears     struct array: shaft, plane, z, mn, b, parent (the gear that drives it, 0 for a
%               drive gear), F, F_static (force of the mesh with its parent [N]), both (its
%               teeth bend both ways)
%     host      1xP the shaft that carries the drive gear of each plane
%     sense     0, or +1/-1: the directions asked for need an engine output shaft that turns
%               clockwise / counter-clockwise seen from behind
%     idlers    how many idlers there are
%     circles   what the box encloses: [x y D] of the tips, seats and pads with their metal
%     outline   private/belt of them: area [mm²] and length [mm]
%     depth     of the box [mm]
%     mass_kg   the mass by the relations of gbd.agb.planBound with the widths each mesh needs
%     reach     how far the box, with its joint flange, or an accessory reaches from the
%               propeller axis [mm], and free, how far the reducer does
%   W is [] when no layout fits; why then names what stood in the way most: 'gear', 'shaft',
%   'seat', 'accessory', 'keep_out', 'radius', 'rotation' or 'strength'.

r = gbd.agb.rules();
full = struct('beam', 10, 'd_shaft', [], 'D_seat', [], 'idler', zeros(numel(A), 2), 'drive', [0 0], 'R_max_mm', [], 'rotation', '', 'flat', 0);
if nargin > 5
    for f = reshape(intersect(fieldnames(opt), fieldnames(full)), 1, [])
        full.(f{1}) = opt.(f{1});
    end
end
opt = full;
K = numel(A);
O = obstacles(Y, t, opt);
behind = arrayfun(@(a) rearOf(O, a), A, 'UniformOutput', false);
[~, ~, x] = gbd.agb.planBound(p, t, A, in);
planes = find(~isnan(p.host));
M = 48;                                     % directions of the outline while placing
turn = (0:M - 1) * 2 * pi / M;
dirs = [cos(turn); sin(turn)];
rim = r.gap_wall + r.wall;
stop = struct('gear', 0, 'shaft', 0, 'seat', 0, 'accessory', 0, 'keep_out', 0, 'radius', 0, 'rotation', 0, ...
    'strength', 0);
depth = sum(x.w) + r.gap_wall * (numel(planes) + 1) + 16;

% ---- the sizes of the shafts, as far as they are known before the forces are
dr = driveOf(t, in, r);
if dr.D_seat > 0
    dr.r_shaft = max(dr.r_shaft, opt.drive(1) / 2);
    dr.D_seat = max(dr.D_seat, opt.drive(2));
end
d_shaft = opt.d_shaft;
D_seat = opt.D_seat;
run = gbd.agb.brgRun(in);
if isempty(d_shaft)
    [d_shaft, D_seat] = deal(zeros(1, K));
end
need = max([A.d_min], torsion(x.T_lim, in));
[d_new, ~, D_new] = seats(need, p.n, run.nu);
open = d_shaft == 0;
[d_shaft(open), D_seat(open)] = deal(d_new(open), D_new(open));
G0 = p.z .* mAt(p) / 2;                     % pitch radii of the gears of the accessories
root = G0 - 1.25 * mAt(p);
root(p.at == 0) = Inf;
for q = planes(p.host(planes) > 0)
    root(p.host(q)) = min(root(p.host(q)), (p.zd(q) / 2 - 1.25) * p.m(q));
end
if any(2 * root < d_shaft - 1e-9)           % a gear without room for the shaft that carries it
    [W, why] = deal([], 'shaft');
    return
end
drives = zeros(0, 5);                       % drive gears: plane, host, r, tip, z
for q = planes
    drives(end + 1, :) = [q, p.host(q), p.zd(q) * p.m(q) / 2, p.zd(q) * p.m(q) / 2 + p.m(q), p.zd(q)]; %#ok<AGROW>
end

% ---- the first state: the take-off with its drive gears
% gears: 1 plane, 2 x, 3 y, 4 r, 5 tip, 6 rot, 7 parent, 8 acc (0 drive, -1 idler), 9 z
% F: force of the mesh that drives each gear (running, starting, added by a jam), b its width
% shafts: 1 x, 2 y, 3 r, 4 r_seat, 5 acc (0 take-off, -1 idler);  env: x, y, R, side
s = struct('G', zeros(0, 9), 'F', zeros(0, 3), 'b', zeros(0, 1), 'Sh', [t.xy, dr.r_shaft, dr.D_seat / 2, 0], 'E', zeros(0, 4), ...
    'h', -Inf(1, M), 'm', 0, 'sense', senseOf(opt.rotation));
for q = find(drives(:, 2) == 0).'
    s = addGear(s, [drives(q, 1), t.xy, drives(q, 3:4), t.rot, 0, 0, drives(q, 5)]);
end
ring = 0;
if O.nose > 0           % bolts and pins stand round the nose, clear of it and of the drive gears
    ring = max(O.nose + 7, max(s.G(:, 5)) + r.gap_tip + r.nose_col) + r.nose_col - r.wall;
end
s.h = max(s.h, support(t.xy, max([dr.D_seat / 2 + r.boss, dr.r_shaft + rim, ring])));
if ~besideEngine(s.h)
    [W, why] = deal([], 'keep_out');
    return
end
beam = s;
for k = find(p.at == 0)                     % on the end of the take-off shaft
    side = O.sides(1);
    [ok, sense] = turns(A(k).rotation, side, t.rot, s.sense);
    if ~ok || ~clearOfCircles(t.xy, k, side) || (A(k).side ~= "any" && ~strcmp(A(k).side, faceOf(side)))
        [W, why] = deal([], 'keep_out');
        return
    end
    beam.sense = sense;
    beam.E(end + 1, :) = [t.xy, A(k).D / 2, side];
    beam.h = max(beam.h, support(t.xy, A(k).D_pad / 2));
end

% ---- the accessories in turn
order = sortrows([p.at(p.at > 0).', -G0(p.at > 0).', find(p.at > 0).']);
for k = order(:, 3).'
    next = {};
    score = zeros(0, 1);
    for j = 1:numel(beam)
        [c, sc] = children(beam(j), k);
        next = [next, c]; %#ok<AGROW>
        score = [score; sc]; %#ok<AGROW>
    end
    if isempty(next)
        W = [];
        why = blame(stop);
        return
    end
    place8 = cellfun(@(c) mod(floor(atan2(c.xy(2) - t.xy(2), c.xy(1) - t.xy(1)) / (pi / 4) + 1e-6), 8), next);
    [~, first] = unique([round(score, 4), place8(:)], 'rows', 'stable');   % mirror images count once
    o = inOrder(score(first));
    first = first(o(1:min(opt.beam, end)));
    beam = cellfun(@(c) grow(beam, c), next(first));
end

% ---- the loads of each mesh, the widths and the mass of the layouts that are left
W = [];
why = 'strength';
least = Inf;
for j = 1:numel(beam)
    w = train(beam(j));
    if isempty(w)
        continue
    end
    price = round(w.mass_kg + opt.flat * max(w.reach - w.free, 0), 3);     % equal ones: the first
    if price < least
        [W, why, least] = deal(w, '', price);
    end
end

% ------------------------------------------------------------ one more accessory

    function [list, score] = children(s, k)
        % The best places of accessory k in the layout s, as cells {parent, idler, xy, side,
        % sense} with their scores.
        list = {};
        score = zeros(0, 1);
        q = p.at(k);
        host = p.host(q);
        G = s.G;
        if host > 0 && ~any(G(:, 1) == q)   % the drive gear stands on the shaft of its host
            error('gbd:agb:place', 'The host of plane %d is not placed yet.', q);
        end
        m = p.m(q);
        rk = G0(k);
        mine = drives(drives(:, 2) == k, :);        % drive gears this shaft carries
        big = max([rk + m; mine(:, 4)]);
        load = [x.Fc(k), x.Fst(k), x.Fj(k)];
        for g = find(G(:, 1) == q).'
            path = carry(s, g, load);       % the gears before g take the force too
            if isempty(path)
                stop.strength = stop.strength + 1;
                continue
            end
            % ---- in mesh with gear g
            R = G(g, 4) + rk;
            th = [(0:10:350) * pi / 180, arcs(s, g, k, R, rk + m)].';
            xy = G(g, 2:3) + R * [cos(th), sin(th)];
            b = width(G(g, 9), p.z(k), m, load, G(g, 7) > 0, false);
            if isnan(b)
                stop.strength = stop.strength + 1;
            else
                take(s, k, g, 0, zeros(numel(th), 2), xy, -G(g, 6), mine, big, path, [0 b]);
            end
            % ---- over an idler
            beside = G(G(:, 1) ~= q & vecnorm(G(:, 2:3) - G(g, 2:3), 2, 2) < 1e-6, 5);
            [just, hole] = deal(r.teeth_second_min);
            for turn_ = 1:2                 % its shaft depends on its speed and so on its teeth
                just = max(r.teeth_second_min, ...
                    ceil(2 * (max([0; beside]) + idlerSize(q, k, just) / 2 + r.gap_tip - G(g, 4)) / m - 1e-9));
                hole = max(r.teeth_second_min, ceil(idlerSize(q, k, hole) / m + 2.5 - 1e-9));
            end
            zi = unique([just, hole, round([1 1.25 1.6 2 2.5 3.2 4 5] * r.teeth_second_min)]);
            zi = zi(zi <= r.teeth_max);
            zi = zi((zi - 2.5) * m >= idlerSize(q, k, zi) - 1e-9);      % a hole for its shaft
            if isempty(zi)
                stop.shaft = stop.shaft + 1;
                continue
            end
            bi = [width(G(g, 9), zi, m, load, G(g, 7) > 0, true); width(zi, p.z(k), m, load, true, false)];
            strong = all(isfinite(bi), 1);
            if ~any(strong)
                stop.strength = stop.strength + 1;
                continue
            end
            [w, a1, a2] = ndgrid(find(strong), (0:15:345) * pi / 180, (-120:30:120) * pi / 180);
            [w, a1, a2] = deal(w(:), a1(:), a2(:));
            zi = zi(w).';
            ri = zi * m / 2;
            at = G(g, 2:3) + (G(g, 4) + ri) .* [cos(a1), sin(a1)];
            xy = at + (ri + rk) .* [cos(a1 + a2), sin(a1 + a2)];
            take(s, k, g, zi, at, xy, G(g, 6), mine, big, path, bi(:, w).');
        end

        function take(s, k, g, zi, at, xy, rot, mine, big, path, b)
            % The free places among xy (with idlers of zi teeth at at) and their scores. path:
            % the layout with the force of the accessory on the gears before; b the widths of
            % the mesh with g and of that with the idler.
            idler = numel(zi) > 1;
            m = p.m(p.at(k));
            tip = G0(k) + m;
            ok = true(size(xy, 1), 1);
            if idler
                tip_i = zi * m / 2 + m;
                [di, Di] = idlerSize(p.at(k), k, zi);
                ok = clear(s, g, at, tip_i, di / 2, Di / 2, p.at(k), ok);
                a = zi * m / 2 + G0(k);
                fits = a >= (Di + D_seat(k)) / 2 + r.gap_seat - 1e-9;
                for d = mine.'
                    fits = fits & a >= d(4) + di / 2 + r.gap_tip - 1e-9;
                end
                ok = count(ok, fits, 'seat');
                parent = hypot(xy(:, 1) - G(g, 2), xy(:, 2) - G(g, 3));
                ok = count(ok, parent >= G(g, 5) + tip + r.gap_tip - 1e-9, 'gear');
            end
            ok = clear(s, g * ~idler, xy, tip, d_shaft(k) / 2, D_seat(k) / 2, p.at(k), ok);
            for d = mine.'                  % the drive gears on this shaft beside what stands
                ok = clear(s, 0, xy, d(4) * ones(size(ok)), d_shaft(k) / 2, D_seat(k) / 2, d(1), ok);
            end
            if ~any(ok)
                return
            end
            allowed = O.sides;
            if ~strcmp(A(k).side, 'any')
                allowed = intersect([O.sides, O.forced], 1 - 2 * strcmp(A(k).side, 'front'));
            end
            for side = allowed
                [right, sense] = turns(A(k).rotation, side, rot, s.sense);
                if ~right
                    stop.rotation = stop.rotation + sum(ok);
                    continue
                end
                free = envelope(s, k, side, xy, ok);
                i = find(free);
                if isempty(i)
                    continue
                end
                h = s.h;
                P = xy(i, :) * dirs;
                H = max(h, P + max([big + rim, D_seat(k) / 2 + r.boss, A(k).D_pad / 2]));
                if idler
                    H = max(H, at(i, :) * dirs + max(tip_i(i) + rim, Di(i) / 2 + r.boss));
                end
                clears = besideEngine(H);
                stop.keep_out = stop.keep_out + sum(~clears);
                if ~any(clears)
                    continue
                end
                [i, H] = deal(i(clears), H(clears, :));
                bi = b(min(i, end), :);
                m_i = gearMass(2 * G0(k), bi(:, 2), r, in.rho_steel);
                if idler
                    m_i = m_i + idlerMass(zi(i) * m, max(bi, [], 2), di(i));
                end
                [area, len] = belt(H);
                sc = path.m + m_i + in.rho_al * r.wall * r.housing_factor * (2 * area + len * depth);
                if opt.flat > 0
                    reach = max(max(H, [], 2) + O.flange, hypot(xy(i, 1), xy(i, 2)) + A(k).D / 2);
                    sc = sc + opt.flat * max(max(reach, reachOf(s.E)) - O.free, 0);
                end
                o = inOrder(sc);
                o = o(1:min(6, end));
                m_i = m_i + zeros(numel(i), 1);
                for u = o.'
                    z = 0;
                    if idler
                        z = zi(i(u));
                    end
                    list{end + 1} = struct('s', path, 'k', k, 'g', g, 'zi', z, 'at', at(i(u), :), 'xy', xy(i(u), :), ...
                        'side', side, 'sense', sense, 'rot', rot, 'b', bi(min(u, end), :), ...
                        'm', path.m + m_i(u), 'h', H(u, :)); %#ok<AGROW>
                    score(end + 1, 1) = sc(u); %#ok<AGROW>
                end
            end
        end
    end

    function th = arcs(s, g, k, R, tip)
        % The angles about gear g at which accessory k just clears another gear of its plane or
        % the envelope of another accessory.
        q = p.at(k);
        same = s.G(:, 1) == q;
        same(g) = false;
        shut = behind{k};
        C = [s.G(same, 2:3), s.G(same, 5) + tip + r.gap_tip; s.E(:, 1:2), s.E(:, 3) + A(k).D / 2 + r.gap_unit; ...
            shut(:, 1:2), shut(:, 3) + A(k).D / 2 + r.gap_unit];
        v = C(:, 1:2) - s.G(g, 2:3);
        d = hypot(v(:, 1), v(:, 2));
        c = (R^2 + d.^2 - (C(:, 3) + 1e-6).^2) ./ (2 * R * d);
        on = abs(c) < 1 & d > 1e-6;
        psi = atan2(v(on, 2), v(on, 1));
        th = [psi + acos(c(on)); psi - acos(c(on))].';
    end

    function ok = clear(s, g, xy, tip, rs, Rb, plane, ok)
        % Whether a gear of tip radius tip in the plane, on a shaft rs with seats Rb, at xy
        % clears the layout s; g is the gear it meshes with (0: none, the check of its gap is
        % then made for all).
        for c = O.inner.'
            ok = count(ok, far(xy, c(1:2), c(3) + max(tip, Rb) + r.gap_wall + r.wall), 'keep_out');
        end
        for j = 1:size(s.G, 1)
            c = s.G(j, :);
            if c(1) == plane
                if j ~= g
                    ok = count(ok, far(xy, c(2:3), c(5) + tip + r.gap_tip), 'gear');
                end
            else
                ok = count(ok, far(xy, c(2:3), c(5) + rs + r.gap_tip), 'shaft');
            end
        end
        for c = s.Sh.'
            ok = count(ok, far(xy, c(1:2), c(4) + Rb + r.gap_seat), 'seat');
            if g == 0 || any(abs(c(1:2).' - s.G(max(g, 1), 2:3)) > 1e-6)
                ok = count(ok, far(xy, c(1:2), c(3) + tip + r.gap_tip), 'shaft');
            end
        end
    end

    function ok = besideEngine(H)
        % Whether outlines with the support values H, a row each, keep clear of the engine
        % shaft with their joint flange: a line has to pass between the two.
        ok = true(size(H, 1), 1);
        for c = O.tunnel.'
            ok = ok & max(c(1:2).' * dirs - H, [], 2) >= c(3) + O.flange - 1e-9;
        end
    end

    function ok = envelope(s, k, side, xy, ok)
        % Whether accessory k on this side clears the others and what may not be touched.
        Rk = A(k).D / 2;
        if isfinite(O.R_max)
            ok = count(ok, hypot(xy(:, 1), xy(:, 2)) + Rk <= O.R_max + 1e-9, 'radius');
        end
        for c = s.E(s.E(:, 4) == side, :).'
            ok = count(ok, far(xy, c(1:2), c(3) + Rk + r.gap_unit), 'accessory');
        end
        shut = O.front;
        if side > 0
            shut = behind{k};
        end
        for c = shut.'
            ok = count(ok, far(xy, c(1:2), c(3) + Rk + r.gap_unit), 'keep_out');
        end
        if side == -1 && ~isempty(O.hull)
            ok = count(ok, beside(xy, O.hull) >= O.hull(5) + Rk + r.gap_unit - 1e-9, 'keep_out');
        end
    end

    function ok = clearOfCircles(xy, k, side)
        % The same for an accessory on the end of the take-off shaft.
        ok = envelope(struct('E', zeros(0, 4)), k, side, xy, true);
    end

    function ok = count(ok, now, what)
        % ok and now; what stopped a place that was free until here is counted.
        stop.(what) = stop.(what) + sum(ok & ~now);
        ok = ok & now;
    end

    function s = grow(~, c)
        % The layout c.s with accessory c.k at its place.
        s = c.s;
        k = c.k;
        q = p.at(k);
        parent = c.g;
        if c.zi > 0
            ri = c.zi * p.m(q) / 2;
            [di, Di] = idlerSize(q, k, c.zi);
            s = addGear(s, [q, c.at, ri, ri + p.m(q), -s.G(c.g, 6), c.g, -1, c.zi]);
            parent = size(s.G, 1);
            [s.F(parent, :), s.b(parent)] = deal([x.Fc(k), x.Fst(k), x.Fj(k)], max(c.b));
            s.Sh(end + 1, :) = [c.at, di / 2, Di / 2, -1];
        end
        s = addGear(s, [q, c.xy, G0(k), G0(k) + p.m(q), c.rot, parent, k, p.z(k)]);
        [s.F(end, :), s.b(end)] = deal([x.Fc(k), x.Fst(k), x.Fj(k)], c.b(2));
        s.Sh(end + 1, :) = [c.xy, d_shaft(k) / 2, D_seat(k) / 2, k];
        for d = drives(drives(:, 2) == k, :).'
            s = addGear(s, [d(1), c.xy, d(3:4).', c.rot, 0, 0, d(5)]);
        end
        s.E(end + 1, :) = [c.xy, A(k).D / 2, c.side];
        s.h = c.h;
        s.m = c.m;
        s.sense = c.sense;
    end

    function s = carry(s, g, load)
        % The layout s with the force of one more accessory on gear g and those before it, their
        % widths and the mass this adds; [] when a mesh gets too weak.
        j = g;
        while s.G(j, 7) > 0
            up = s.G(j, 7);
            s.F(j, 1:2) = s.F(j, 1:2) + load(1:2);
            s.F(j, 3) = max(s.F(j, 3), load(3));
            b = width(s.G(up, 9), s.G(j, 9), p.m(s.G(j, 1)), s.F(j, :), s.G(up, 7) > 0, true);
            if isnan(b)
                s = [];
                return
            end
            for i = [up j]
                more = max(b - s.b(i), 0);
                s.m = s.m + gearMass(2 * s.G(i, 4), more, r, in.rho_steel);
                s.b(i) = s.b(i) + more;
            end
            j = up;
        end
    end

    function b = width(z1, z2, m, load, both1, both2)
        % The width of a mesh under the forces load; its teeth bend both ways where the engine
        % is started through it and it runs accessories too.
        rev = load(1) > 0 && load(2) > 0;
        F = max(load(1), load(2));
        b = gbd.agb.leastWidth(z1, z2, m, F, max(load(1) + load(3), F), both1 || rev, both2 || rev, in, r);
    end

    function s = addGear(s, row)
        s.G(end + 1, :) = row;
        s.F(end + 1, :) = [0 0 0];
        s.b(end + 1, 1) = r.width_min;
        s.h = max(s.h, support(row(2:3), row(5) + rim));
    end

    function h = support(xy, R)
        h = xy * dirs + R;
    end

    function [d, D] = idlerSize(q, k, z)
        % The shaft and the bearings of idlers of z teeth that pass on the force of accessory k
        % in plane q: bent by twice the force midway between bearings depth - 16 mm apart, fully
        % reversed; no less than what is known, and with an oil film at the speed z gives.
        F = max(x.Fc(k), x.Fst(k));
        F_lim = max(x.Fc(k) + x.Fj(k), F);
        L = (depth - 8) / 1000;
        W = max(in.Kf * in.nf_min * 2 * F * L / 4 / (0.5 * in.shaft_su * in.ka * in.ke * 0.95), ...
            in.ult_factor * 2 * F_lim * L / 4 / in.shaft_su) * 1e3;       % mm³
        [d, ~, D] = seats((32 * W / (pi * (1 - in.shaft_bore^4)))^(1 / 3));
        if isnan(d)
            [d, D] = deal(200, 380);
        end
        d = min(d, (r.teeth_second_min - 2.5) * p.m(q));
        [teeth, ~, same] = unique(z(:));    % few sizes stand at thousands of places
        [d_min, ~, D_min] = seats(max(opt.idler(k, 1), 10) * ones(size(teeth)), p.nd(q) * p.zd(q) ./ teeth, run.nu);
        d_min(isnan(d_min)) = Inf;          % no bearing turns on a film at this speed
        D = D * ones(size(teeth));
        D(d_min > d) = D_min(d_min > d);
        [d, D] = deal(max(d, d_min), max(D, opt.idler(k, 2)));
        [d, D] = deal(reshape(d(same), size(z)), reshape(D(same), size(z)));
    end

    function m = idlerMass(d, b, d_s)
        % An idler of pitch diameter d and width b with its shaft and bearings [kg].
        [~, m2] = seats(d_s);
        m = gearMass(d, b, r, in.rho_steel) + m2 ...
            + in.rho_steel * pi / 4 * d_s.^2 * (1 - in.shaft_bore^2) * depth;
    end

% ------------------------------------------------------------ the finished train

    function w = train(s)
        % The layout s with the force and the width of each mesh; [] when a mesh is too weak.
        G = s.G;
        n = size(G, 1);
        [Fc, Fst, Fj] = deal(zeros(n, 1));
        for j = n:-1:1                      % from the ends of each plane to its drive gear
            k = G(j, 8);
            if k > 0
                Fc(j) = Fc(j) + x.Fc(k);
                Fst(j) = Fst(j) + x.Fst(k);
                Fj(j) = max(Fj(j), x.Fj(k));
            end
            g = G(j, 7);
            if g > 0
                Fc(g) = Fc(g) + Fc(j);
                Fst(g) = Fst(g) + Fst(j);
                Fj(g) = max(Fj(g), Fj(j));
            end
        end
        driven = find(G(:, 7) > 0);
        up = G(driven, 7);
        mn = p.m(G(:, 1)).';
        middle = ismember((1:n).', up) & G(:, 7) > 0;       % one gear drives it, it drives another
        both = middle | (Fc > 0 & Fst > 0);
        F = max(Fc, Fst);
        Fs = max(Fc + Fj, F);
        b = gbd.agb.leastWidth(G(up, 9), G(driven, 9), mn(driven), F(driven), Fs(driven), ...
            both(up) | both(driven) & Fst(driven) > 0, both(driven), in, r);
        w = [];
        if any(isnan(b))
            return
        end
        wide = accumarray([up; driven], [b; b], [n 1], @max);
        nP = numel(planes);
        planeW = accumarray(G(:, 1), wide, [max(planes) 1], @max).';
        H = sum(planeW) + r.gap_wall * (nP + 1) + 16;

        Sh = s.Sh;
        nS = size(Sh, 1);
        on = zeros(n, 1);
        for j = 1:n
            on(j) = find(vecnorm(Sh(:, 1:2) - G(j, 2:3), 2, 2) < 1e-6, 1);
        end
        names = cell(1, nS);
        [T, T_lim, speed, rot, side] = deal(zeros(1, nS));
        idlers = 0;
        for j = 1:nS
            k = Sh(j, 5);
            g = find(on == j, 1);
            rot(j) = G(g, 6);
            if k == 0
                [names{j}, T(j), T_lim(j), speed(j)] = deal('drive', x.T0, x.T0_lim, t.n);
            elseif k > 0
                [names{j}, T(j), T_lim(j), speed(j)] = deal(A(k).id, x.T(k), x.T_lim(k), p.n(k));
            else
                idlers = idlers + 1;
                names{j} = sprintf('idler_%d', idlers);
                speed(j) = p.nd(G(g, 1)) * p.zd(G(g, 1)) / G(g, 9);
            end
        end
        if any(p.at == 0)
            side(1) = O.sides(1);
        end
        for j = find(Sh(:, 5) > 0).'
            e = find(vecnorm(s.E(:, 1:2) - Sh(j, 1:2), 2, 2) < 1e-6, 1);
            side(j) = s.E(e, 4);
        end
        acc = max(Sh(:, 5), 0);
        acc(1) = max([0, find(p.at == 0, 1)]);
        w = struct();
        w.shafts = struct('name', names, 'acc', num2cell(acc.'), 'xy', num2cell(Sh(:, 1:2), 2).', ...
            'n', num2cell(speed), 'rot', num2cell(rot), 'T', num2cell(T), 'T_lim', num2cell(T_lim), ...
            'd', num2cell(2 * Sh(:, 3).'), 'D_seat', num2cell(2 * Sh(:, 4).'), 'side', num2cell(side));
        w.gears = struct('shaft', num2cell(on.'), 'plane', num2cell(G(:, 1).'), 'z', num2cell(G(:, 9).'), ...
            'mn', num2cell(mn.'), 'b', num2cell(wide.'), 'parent', num2cell(G(:, 7).'), 'F', num2cell(F.' .* (G(:, 7) > 0).'), ...
            'F_static', num2cell(Fs.' .* (G(:, 7) > 0).'), 'both', num2cell(both.'));
        w.host = NaN(1, max(planes));
        for q = planes
            w.host(q) = on(find(G(:, 1) == q & G(:, 7) == 0, 1));
        end
        w.sense = s.sense;
        w.idlers = idlers;
        w.circles = [G(:, 2:3), 2 * (G(:, 5) + rim); Sh(:, 1:2), 2 * (Sh(:, 4) + r.boss)];
        for j = find([w.shafts.acc] > 0)
            w.circles(end + 1, :) = [w.shafts(j).xy, A(w.shafts(j).acc).D_pad];
        end
        w.ring = 2 * ring;
        if w.ring > 0
            w.circles(end + 1, :) = [t.xy, w.ring];
        end
        fine = (0:359) * pi / 180;
        [area, len] = belt(max(w.circles(:, 1:2) * [cos(fine); sin(fine)] + w.circles(:, 3) / 2, [], 1));
        w.outline = [area, len];
        w.reach = max([vecnorm(w.circles(:, 1:2), 2, 2) + w.circles(:, 3) / 2 + O.flange; reachOf(s.E)]);
        w.free = O.free;
        w.depth = H;
        [~, m2] = seats(2 * Sh(2:end, 3));
        quill = in.rho_steel * sum(arrayfun(@(a) a.q.V, A));
        w.mass_kg = sum(gearMass(2 * G(:, 4), wide, r, in.rho_steel)) + sum(m2) + dr.m_seats + quill + K * r.pad_mass ...
            + in.rho_steel * pi / 4 * (1 - in.shaft_bore^2) * sum((2 * Sh(2:end, 3)).^2) * H ...
            + in.rho_al * r.wall * r.housing_factor * (2 * area + len * H);
    end
end

% ---------------------------------------------------------------- small relations

function m = mAt(p)
% The module of the gear of each accessory, 0 without one [mm].
m = zeros(1, numel(p.at));
m(p.at > 0) = p.m(p.at(p.at > 0));
end

function d = torsion(T, in)
% The hollow shaft that holds the static torque T [N·m] with the safety of the design [mm].
tau = min(in.shaft_sy, in.shaft_su / in.ult_factor) / sqrt(3);
d = (16e3 * T / (pi * tau * (1 - in.shaft_bore^4))).^(1 / 3);
end

function s = senseOf(rotation)
s = strcmp(rotation, 'cw') - strcmp(rotation, 'ccw');
end

function f = faceOf(side)
f = 'rear';
if side < 0
    f = 'front';
end
end

function [ok, sense] = turns(rotation, side, rot, sense)
% Whether a shaft that turns rot may carry an accessory with this rotation on this side. Seen
% facing the pad: on the rear that is seen from behind, on the front from ahead. sense 0: the
% direction of the engine is still open, the first accessory that asks for one sets it.
c = strcmp(rotation, 'cw') - strcmp(rotation, 'ccw');
ok = true;
if c == 0
    return
end
need = rot * side * c;                      % sense of the engine output shaft it needs
if sense == 0
    sense = need;
end
ok = sense == need;
end

function ok = far(xy, c, d)
% Whether the places xy lie at least d from the point c; the smallest gap may be met exactly.
ok = (xy(:, 1) - c(1)).^2 + (xy(:, 2) - c(2)).^2 >= (d - 1e-9).^2;
end

function R = reachOf(E)
% How far the envelopes E, rows [x y R side], reach from the propeller axis, 0 for none [mm].
R = max([0; hypot(E(:, 1), E(:, 2)) + E(:, 3)]);
end

function d = beside(xy, L)
% The distance of the places xy from the line between two points, L = [x1 y1 x2 y2 ...].
v = L(3:4) - L(1:2);
u = 0;
if any(v ~= 0)
    u = min(max((xy - L(1:2)) * v.' / (v * v.'), 0), 1);
end
c = L(1:2) + u .* v;
d = hypot(xy(:, 1) - c(:, 1), xy(:, 2) - c(:, 2));
end

function why = blame(stop)
f = fieldnames(stop);
[~, i] = max(structfun(@(x) x, stop));
why = f{i};
end
