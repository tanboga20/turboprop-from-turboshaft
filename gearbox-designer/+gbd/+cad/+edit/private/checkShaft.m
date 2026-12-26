function W = checkShaft(E, part)
%CHECKSHAFT The rules of a shaft body (gbd.cad.edit.check).

W = gbd.calc.warn();
S = shaftSteps(E);
items = E.items;
rule = @gbd.cad.edit.rule;
tol = rule('table_tol');
tiny = 1e-9;
stepOf = @(I) find(strcmp({items(S.k).id}, I.on), 1);

% ---------------------------------------------------------------- the ends of the steps
room = zeros(S.n, 2);                      % length a chamfer, fillet or relief takes there
for j = 1:S.n
    I = items(S.k(j));
    sides = {'start', 'end'};
    for e = 1:2
        here = @(type) items(strcmp({items.type}, type) & strcmp({items.on}, I.id) & strcmp({items.side}, sides{e}));
        [kind, R] = cornerOf(S, j, sides{e});
        c = here('chamfer');
        f = here('fillet');
        u = here('relief');
        if ~isempty(c)
            if ~strcmp(kind, 'edge')
                W(end + 1) = mark('no_edge', c.id, 'error', {}, {}); %#ok<AGROW>
            else
                high = S.R(j) - R - beside(j, e);
                if c.c >= high - tiny
                    W(end + 1) = mark('chamfer_high', c.id, 'error', {c.c, high}, {roundedTo(high, 'down')}); %#ok<AGROW>
                end
                room(j, e) = c.c;
            end
        end
        if ~isempty(u)
            W = [W, relief(u, j, kind, R)]; %#ok<AGROW>
            room(j, e) = u.L;
            if ~isempty(f)
                W(end + 1) = mark('fillet_in_relief', f.id, 'info', {}, {}); %#ok<AGROW>
            end
        elseif ~isempty(f)
            i = j - 3 + 2 * e;
            if ~strcmp(kind, 'root')
                W(end + 1) = mark('no_root', f.id, 'error', {}, {}); %#ok<AGROW>
            elseif strcmp(items(S.k(i)).type, 'teeth')
                W(end + 1) = mark('fillet_at_teeth', f.id, 'error', {}, {}); %#ok<AGROW>
            else
                if f.r > R - S.R(j) - tiny
                    W(end + 1) = mark('fillet_high', f.id, 'error', {f.r, R - S.R(j)}, ...
                        {roundedTo(R - S.R(j), 'down')}); %#ok<AGROW>
                end
                room(j, e) = f.r;
            end
        end
    end
    L = S.z1(j) - S.z0(j);
    if sum(room(j, :)) > L + tiny
        W(end + 1) = mark('step_short', I.id, 'error', {L, sum(room(j, :))}, {roundedTo(sum(room(j, :)), 'up')}); %#ok<AGROW>
    end
end

% ---------------------------------------------------------------- the operations on the steps
cuts = items(ismember({items.type}, {'groove', 'relief', 'keyway', 'cross_hole'}));
for k = 1:numel(cuts)
    I = cuts(k);
    j = stepOf(I);
    L = S.z1(j) - S.z0(j);
    z = cutRange(I, L);
    if strcmp(I.type, 'keyway') && ~strcmp(I.form, 'B') && I.L < I.b - tiny
        W(end + 1) = mark('keyway_short', I.id, 'error', {I.L, I.b}, {I.b}); %#ok<AGROW>
    end
    if ~strcmp(I.type, 'relief')
        free = [room(j, 1), L - room(j, 2)];
        if z(1) < free(1) - tiny || z(2) > free(2) + tiny
            W(end + 1) = mark('outside', I.id, 'error', {z(1), z(2), free(1), free(2)}, ...
                {diff(z), diff(free), free(1), free(2)}); %#ok<AGROW>
        end
    end
    for q = cuts(1:k - 1)
        if ~strcmp(q.on, I.on) || apart(q, I, S.R(j))
            continue
        end
        y = cutRange(q, L);
        gap = max(z(1) - y(2), y(1) - z(2));
        if gap < -tiny
            W(end + 1) = mark('overlap', I.id, 'error', {gbd.cad.edit.itemName(q), y(1), y(2)}, ...
                {gbd.cad.edit.itemName(q), y(1), y(2)}); %#ok<AGROW>
        elseif gap < rule('cut_gap') - tiny
            W(end + 1) = mark('close', I.id, 'warning', {gbd.cad.edit.itemName(q), gap}, {rule('cut_gap')}); %#ok<AGROW>
        end
    end
end

% ---------------------------------------------------------------- the wall round the bore
for I = items
    switch I.type
        case 'step'
            [bottom, what] = deal(I.d / 2, 'step');
            d = I.d;
        case 'teeth'
            d = part.gear.df;
            [bottom, what] = deal(d / 2, 'teeth');
        case {'groove', 'relief'}
            [bottom, what] = deal(I.d / 2, 'cut');
            d = 2 * S.R(stepOf(I));
            if I.d >= d - tiny
                W(end + 1) = mark('cut_shallow', I.id, 'error', {I.d, d}, {d}); %#ok<AGROW>
                continue
            end
        case 'keyway'
            d = 2 * S.R(stepOf(I));
            [bottom, what] = deal(d / 2 - I.t, 'keyway');
            if I.b >= d - tiny || bottom <= tiny
                W(end + 1) = mark('keyway_large', I.id, 'error', {I.b, I.t, d}, {d}); %#ok<AGROW>
                continue
            end
        case 'spline'
            d = 2 * S.R(stepOf(I));
            g = gbd.calc.shafthub.spline(I.m, I.n, 'flat', 0);
            [bottom, what] = deal(g.D_ie / 2, 'spline');
        otherwise
            continue
    end
    if S.ri == 0
        continue
    end
    wall = bottom - S.ri;
    least = rule('wall_ratio') * d;
    if wall <= tiny
        W(end + 1) = mark('bore_through', I.id, 'error', {2 * S.ri, 2 * bottom}, {roundedTo(max(2 * (bottom - least), 0), 'down')}); %#ok<AGROW>
    elseif wall < least - tiny
        limit = roundedTo(max(2 * (bottom - least), 0), 'down');
        W(end + 1) = mark(['wall_' what], I.id, 'warning', {wall, least}, {limit}); %#ok<AGROW>
    end
end
for I = items(strcmp({items.type}, 'cross_hole'))
    d = 2 * S.R(stepOf(I));
    if I.d >= d - tiny
        W(end + 1) = mark('hole_wide', I.id, 'error', {I.d, d}, {roundedTo(rule('hole_ratio') * d, 'down')}); %#ok<AGROW>
    elseif I.d > rule('hole_ratio') * d + tiny
        W(end + 1) = mark('hole_large', I.id, 'warning', {I.d, d}, {roundedTo(rule('hole_ratio') * d, 'down')}); %#ok<AGROW>
    end
end
for I = items(strcmp({items.type}, 'centre_hole'))
    W = [W, centreHole(I)]; %#ok<AGROW>
end
for I = items(strcmp({items.type}, 'spline'))
    j = stepOf(I);
    z = [I.z, I.z + I.L];
    L = S.z1(j) - S.z0(j);
    if z(2) > L + tiny
        W(end + 1) = mark('outside', I.id, 'error', {z(1), z(2), 0, L}, {diff(z), L, 0, L}); %#ok<AGROW>
    end
    if I.n < 3
        W(end + 1) = mark('number_spline', I.id, 'error', {fieldName('spline', 'n'), I.n}, {fieldName('spline', 'n')}); %#ok<AGROW>
    end
end
if any(strcmp({W.severity}, 'error'))
    return                                 % the comparisons below need a part that exists
end

% ---------------------------------------------------------------- the standard tables
for I = items
    switch I.type
        case 'groove'
            W = [W, ringGroove(I)]; %#ok<AGROW>
        case 'keyway'
            r = keyRow(2 * S.R(stepOf(I)));
            if isempty(r)
                W(end + 1) = mark('key_range', I.id, 'warning', {2 * S.R(stepOf(I))}, {}); %#ok<AGROW>
            elseif abs(r.b - I.b) > tol || abs(r.t1 - I.t) > tol
                W(end + 1) = mark('key_table', I.id, 'warning', {2 * S.R(stepOf(I)), r.b, r.t1, I.b, I.t}, {r.b, r.t1}); %#ok<AGROW>
            end
        case 'spline'
            g = gbd.calc.shafthub.spline(I.m, I.n, 'flat', 0);
            d = 2 * S.R(stepOf(I));
            if abs(g.D_ee - d) > tol
                W(end + 1) = mark('spline_size', I.id, 'warning', {g.D_ee, d}, {max(round(d / I.m) - 1, 3), g.D_ee}); %#ok<AGROW>
            end
    end
end

% ---------------------------------------------------------------- against the design
W = [W, places(), sections()];
base = shaftSteps(gbd.cad.edit.fromPart(part));
[L, L0] = deal(S.z1(end) - S.z0(1), base.z1(end) - base.z0(1));
if abs(L - L0) > 1e-6
    W(end + 1) = mark('length', items(S.k(end)).id, 'info', {L, L0}, {L0});
end

    function r = beside(j, e)
        % The fillet of the smaller step at this edge, which takes a part of its face.
        i = j - 3 + 2 * e;
        r = 0;
        if i < 1 || i > S.n
            return
        end
        other = {'end', 'start'};
        near = items(strcmp({items.on}, items(S.k(i)).id) & strcmp({items.side}, other{e}));
        near = near(ismember({near.type}, {'fillet', 'relief'}));
        if any(strcmp({near.type}, 'relief'))
            near = near(strcmp({near.type}, 'relief'));
            r = max(near.d / 2 + near.r - S.R(i), 0);
        elseif ~isempty(near)
            r = near.r;
        end
    end

    function w = relief(I, j, kind, R)
        % The place and the shape of an undercut, and its table.
        w = gbd.calc.warn();
        if ~strcmp(kind, 'root')
            w = mark('no_shoulder', I.id, 'error', {}, {});
            return
        end
        h = S.R(j) - I.d / 2;
        least = h / tand(30) + I.r;
        if h > tiny && (I.L < least + 1e-6 || I.r > h + tiny || I.d / 2 + I.r > R)
            w = mark('relief_shape', I.id, 'error', {I.d, I.L, I.r}, {roundedTo(least + 0.01, 'up'), roundedTo(h, 'down')});
            return
        end
        T = gbd.cad.edit.standard('thread_reliefs');
        r = T(abs(T.p - I.p) < 1e-6, :);
        if isempty(r)
            w = mark('pitch_unknown', I.id, 'warning', {I.p}, {T.p(1), T.p(end)});
            return
        end
        dg = 2 * S.R(j) - r.d_minus_dg;
        if abs(dg - I.d) > tol || I.L > r.g2_max + tol || I.L - h / tand(30) < r.g1_min - tol || abs(I.r - r.r) > tol
            w = mark('relief_table', I.id, 'warning', {I.p, 2 * S.R(j)}, {dg, r.g2_max, r.g1_min, r.r});
        end
    end

    function tf = apart(q, I, R)
        % Whether a keyway and a cross hole, or two of one kind, lie at angles of their own.
        tf = false;
        if ~all(ismember({q.type, I.type}, {'keyway', 'cross_hole'}))
            return
        end
        [a1, h1] = sector(q, R);
        [a2, h2] = sector(I, R);
        gap = abs(mod(a1 - a2.' + 180, 360) - 180);
        tf = all(gap(:) > h1 + h2);
    end

    function [a, h] = sector(I, R)
        a = I.a;
        w = I.d;
        if strcmp(I.type, 'keyway')
            w = I.b;
        elseif I.n == 2
            a = I.a + [0 180];
        end
        h = asind(min(w / 2 / R, 1));
    end

    function w = centreHole(I)
        w = gbd.calc.warn();
        at = 1 + (S.n - 1) * strcmp(I.side, 'end');
        c = items(strcmp({items.type}, 'chamfer') & strcmp({items.on}, items(S.k(at)).id) & strcmp({items.side}, I.side));
        face = 2 * S.R(at);
        if ~isempty(c)
            face = face - 2 * c.c;
        end
        cone = (I.d2 - I.d) / 2 / tand(30);
        if S.ri > 0
            w = mark('centre_in_bore', I.id, 'error', {2 * S.ri}, {});
        elseif I.d2 >= face - tiny || I.d2 <= I.d || I.t <= cone + tiny || I.t >= (S.z1(end) - S.z0(1)) / 2
            w = mark('centre_shape', I.id, 'error', {I.d, I.d2, I.t}, {roundedTo(face, 'down'), roundedTo(cone + 0.01, 'up')});
        else
            T = gbd.cad.edit.standard('centre_holes');
            r = T(abs(T.d - I.d) < 1e-6, :);
            if isempty(r)
                w = mark('centre_unknown', I.id, 'warning', {I.d}, {{'1 – 1,6 – 2 – 2,5 – 3,15 – 4 – 6,3 – 10', ...
                    '1 – 1.6 – 2 – 2.5 – 3.15 – 4 – 6.3 – 10'}});
            elseif abs(r.d_cone - I.d2) > tol || I.t < r.t - tol
                w = mark('centre_table', I.id, 'warning', {I.d}, {r.d_cone, r.t});
            end
            fit = T(T.shaft_over < 2 * S.R(at) & T.shaft_upto >= 2 * S.R(at), :);
            if ~isempty(fit) && abs(fit.d - I.d) > 1e-6
                w(end + 1) = mark('centre_size', I.id, 'info', {2 * S.R(at), fit.d}, {fit.d});
            end
        end
    end

    function w = ringGroove(I)
        % DIN 471: the size for this diameter and the length beside the groove.
        w = gbd.calc.warn();
        T = gbd.cad.edit.standard('ring_grooves');
        at = stepOf(I);
        d = 2 * S.R(at);
        r = T(abs(T.d1 - d) < 1e-6, :);
        if isempty(r)
            lo = T.d1(find(T.d1 < d, 1, 'last'));
            hi = T.d1(find(T.d1 > d, 1));
            w = mark('ring_none', I.id, 'warning', {d}, {{listed(lo, hi, 'tr'), listed(lo, hi, 'en')}});
            return
        end
        if abs(r.d2 - I.d) > tol || abs(r.m - I.L) > tol
            w(end + 1) = mark('ring_table', I.id, 'warning', {d, I.d, I.L}, {r.d2, r.m});
        end
        L = S.z1(at) - S.z0(at);
        beyond = [I.z, L - I.z - I.L];      % beside the groove, where the step ends in an edge
        edge = strcmp({cornerOf(S, at, 'start'), cornerOf(S, at, 'end')}, 'edge');
        if any(beyond(edge) < r.n - tol)
            w(end + 1) = mark('ring_edge', I.id, 'warning', {min(beyond(edge)), r.n}, {r.n});
        end
    end

    function w = places()
        % The cylinders and the teeth of the design on the edited shaft.
        w = gbd.calc.warn();
        on = {'bearing_seat_shaft', 'seat', 'spline_seat', 'pin_seat', 'raceway'};
        for s = reshape(part.surfaces, 1, [])
            if strcmp(s.type, 'gear_teeth')
                at = strcmp({items(S.k).type}, 'teeth');
                if abs(S.z0(at) - s.z0) > 1e-6
                    w(end + 1) = mark('teeth_moved', items(S.k(at)).id, 'warning', {S.z0(at), s.z0}, {s.z0 - S.z0(at)}); %#ok<AGROW>
                end
                continue
            elseif ~any(strcmp(s.type, on))
                continue
            end
            name = {gbd.ui.str(['cadedit_seat_' s.type], 'tr'), gbd.ui.str(['cadedit_seat_' s.type], 'en')};
            at = find(S.z0 <= s.z0 + 1e-6 & S.z1 >= s.z1 - 1e-6, 1);
            if isempty(at)
                [~, at] = min(max(S.z0 - mean([s.z0 s.z1]), 0) + max(mean([s.z0 s.z1]) - S.z1, 0));
                w(end + 1) = mark('seat_off', items(S.k(at)).id, 'warning', {name, s.z0, s.z1, s.d}, {s.z0, s.z1, s.d}); %#ok<AGROW>
                continue
            end
            if abs(2 * S.R(at) - s.d) > 1e-6
                w(end + 1) = mark('seat_size', items(S.k(at)).id, 'warning', {name, s.z0, s.z1, s.d, 2 * S.R(at)}, {s.d}); %#ok<AGROW>
            end
            if ~any(strcmp(s.type, {'bearing_seat_shaft', 'pin_seat', 'raceway'}))
                continue
            end
            for cut = cuts(strcmp({cuts.on}, items(S.k(at)).id))
                z = S.z0(at) + cutRange(cut, S.z1(at) - S.z0(at));
                if z(1) < s.z1 - 1e-6 && z(2) > s.z0 + 1e-6
                    code = 'cut_in_seat';
                    severity = 'warning';
                    if strcmp(cut.type, 'cross_hole') && strcmp(s.type, 'raceway')
                        code = 'hole_in_race';
                        severity = 'info';
                    end
                    w(end + 1) = mark(code, cut.id, severity, {name, s.z0, s.z1}, {}); %#ok<AGROW>
                end
            end
            for fill = items(strcmp({items.type}, 'fillet') & strcmp({items.on}, items(S.k(at)).id))
                z = S.z0(at) * strcmp(fill.side, 'start') + S.z1(at) * strcmp(fill.side, 'end');
                most = gbd.cad.rule('shoulder_fillet');
                if strcmp(s.type, 'bearing_seat_shaft') && min(abs([s.z0 s.z1] - z)) < fill.r && fill.r > most + tiny
                    w(end + 1) = mark('fillet_at_bearing', fill.id, 'warning', {fill.r, most}, {most}); %#ok<AGROW>
                end
            end
        end
    end

    function w = sections()
        % The sections weaker than that of the design's check.
        w = gbd.calc.warn();
        [d0, di0, nose] = designSection(part);
        if isnan(d0)
            return
        end
        Z = @(d, di) (d^4 - di^4) / d;
        di = 2 * S.ri;
        weak = @(d, own) Z(d, di) < Z(own, di0) * (1 - tiny);
        wide = find(2 * S.R > d0 + tiny);      % the shoulders and last the propeller flange
        if di > di0 + tiny && weak(d0, d0)
            w(end + 1) = mark('strength_bore', items(strcmp({items.type}, 'bore')).id, 'warning', {di, di0}, {d0, di});
        end
        for one = items
            switch one.type
                case {'step', 'groove', 'relief'}
                    d = one.d;
                case 'spline'
                    g = gbd.calc.shafthub.spline(one.m, one.n, 'flat', 0);
                    d = g.D_ie;
                case 'cross_hole'
                    w(end + 1) = mark('strength_hole', one.id, 'warning', {}, {2 * S.R(stepOf(one)), di}); %#ok<AGROW>
                    continue
                otherwise
                    continue
            end
            own = d0;
            j = find(ismember({items(S.k).id}, {one.id, one.on}), 1);
            if ~isnan(nose) && numel(wide) > 1 && j > wide(end - 1)
                own = nose;                    % the thinner end behind the flange
            end
            if d < own - tiny && weak(d, own)
                w(end + 1) = mark('strength', one.id, 'warning', {d, di, own, di0}, {d, di}); %#ok<AGROW>
            end
        end
    end
end

function s = listed(lo, hi, lang)
% The nearest listed diameters, 'Ø52 – Ø55'.
s = strjoin(arrayfun(@(d) ['Ø' gbd.ui.fmt(d, lang)], [lo, hi], 'UniformOutput', false), ' – ');
end
