function [E, id] = add(E, type, on, side)
%ADD A new item in an editable part, with sizes that suit its place.
%   [E, id] = gbd.cad.edit.add(E, type)
%   [E, id] = gbd.cad.edit.add(E, type, on)
%   [E, id] = gbd.cad.edit.add(E, type, on, side)
%
%   type is one of gbd.cad.edit.types that is not locked, on the id of the item it is to sit
%   on, for a step the one it follows ('' or left out: the first that fits), side 'start' or
%   'end' (left out: the first end with a corner of the right kind and nothing on it). id is
%   the id of the new item, its number one more than the last (gbd.cad.edit.fromPart).
%   The sizes to start from: a ring groove, a keyway, an undercut and a centre hole take those
%   of the standard tables for their diameter; a step takes half of the one it follows, so
%   the part keeps its length; a web brings the hub and the rim it needs, by the rules
%   hub_ratio, rim_modules and web_ratio of gbd.cad.rule; any other is a plain proportion of
%   its place, to be set by the user. gbd.cad.edit.check says what does not fit.
%   Error gbd:cad:editType for a type that cannot be added.

if nargin < 3
    on = '';
end
if nargin < 4
    side = '';
end
T = gbd.cad.edit.types(E.body);
t = T(strcmp({T.type}, type));
if isempty(t) || t.locked
    error('gbd:cad:editType', 'An item of the kind %s cannot be added to %s.', char(type), E.part);
end
E.last = E.last + 1;
I = newItem(type, E.last);
id = I.id;
if ~isempty(t.host)
    hosts = E.items(ismember({E.items.type}, t.host));
    if any(strcmp({hosts.id}, on))
        hosts = hosts(strcmp({hosts.id}, on));
    end
    I.on = hosts(1).id;
end
if strcmp(E.body, 'disc')
    [E, I] = discItem(E, I, side);
    E.items(end + 1) = I;
    return
end
S = shaftSteps(E);
if strcmp(type, 'step')
    k = find(strcmp({E.items.id}, on) & strcmp({E.items.type}, 'step'), 1);
    if isempty(k)
        k = S.k(find(strcmp({E.items(S.k).type}, 'step'), 1, 'last'));
    end
    I.d = E.items(k).d;
    I.L = E.items(k).L / 2;
    E.items(k).L = I.L;
    for q = find(strcmp({E.items.on}, E.items(k).id))
        if strcmp(E.items(q).side, 'end')
            E.items(q).on = I.id;          % what sat on the second half stays where it is
        elseif E.items(q).z >= I.L
            E.items(q).on = I.id;
            E.items(q).z = E.items(q).z - I.L;
        end
    end
    E.items = [E.items(1:k), I, E.items(k + 1:end)];
    return
end
j = find(strcmp({E.items(S.k).id}, I.on), 1);
if t.sided && ~strcmp(type, 'centre_hole')
    [j, I.side] = freeCorner(E, S, type, j, on, side);
    I.on = E.items(S.k(j)).id;
end
if ~isempty(j)
    R = S.R(j);
    L = S.z1(j) - S.z0(j);
end
switch type
    case 'bore'
        I.d = tidy(min(S.R));
    case 'chamfer'
        I.c = gbd.cad.rule('shaft_edge_chamfer');
    case 'fillet'
        [kind, up] = cornerOf(S, j, I.side);
        I.r = gbd.cad.rule('shoulder_fillet');
        if strcmp(kind, 'root')
            I.r = min(I.r, (up - R) / 2);
        end
    case 'groove'
        G = gbd.cad.edit.standard('ring_grooves');
        [~, k] = min(abs(G.d1 - 2 * R));
        I.d = 2 * R - (G.d1(k) - G.d2(k));
        I.L = G.m(k);
        I.z = max(L - G.n(k) - G.m(k) - gbd.cad.rule('shaft_edge_chamfer'), 0);
    case 'relief'
        U = gbd.cad.edit.standard('thread_reliefs');
        U = U(U.p == 1.5, :);
        [I.p, I.d, I.L, I.r] = deal(U.p, 2 * R - U.d_minus_dg, U.g2_max, U.r);
    case 'keyway'
        r = keyRow(2 * R);
        if isempty(r)
            r = struct('b', tidy(R / 2), 't1', tidy(R / 5));
        end
        [I.form, I.b, I.t, I.a] = deal('A', r.b, r.t1, 90);
        I.L = max(2 * floor(0.4 * L), min(1.5 * r.b, L));
        I.z = (L - I.L) / 2;
    case 'cross_hole'
        [I.d, I.z, I.n, I.a] = deal(max(tidy(0.2 * R), 1), L / 2, 1, 90);
    case 'centre_hole'
        I.side = side;
        if isempty(side)
            taken = any(strcmp({E.items.type}, type) & strcmp({E.items.side}, 'start'));
            I.side = pick(taken, 'end', 'start');
        end
        d = 2 * S.R(pick(strcmp(I.side, 'end'), S.n, 1));
        C = gbd.cad.edit.standard('centre_holes');
        k = find(C.shaft_over < d & C.shaft_upto >= d, 1);
        if d <= min(C.shaft_over)
            k = 1;                         % thinner than the shafts of the list: its smallest size
        elseif isempty(k)
            k = find(C.d == 6.3);          % heavier work, up to 1600 kg
        end
        [I.d, I.d2, I.t] = deal(C.d(k), C.d_cone(k), C.t(k));
    case 'spline'
        m = [1 1.25 1.5 2 2.5 3 4 5];
        left = abs(2 * R ./ m - round(2 * R ./ m)) .* m;
        k = find(left < 1e-9 & 2 * R ./ m <= 41, 1);       % the finest with at most 40 teeth
        if isempty(k)
            [~, k] = min(left);
        end
        [I.m, I.n, I.z, I.L] = deal(m(k), max(round(2 * R / m(k)) - 1, 6), 0, L);
end
E.items(end + 1) = I;
end

function [E, I] = discItem(E, I, side)
one = @(type) E.items(strcmp({E.items.type}, type));
gear = one('gear');
bore = one('bore');
rim = gbd.cad.rule('rim_modules') * E.mn;
hub = min(gbd.cad.rule('hub_ratio') * bore.d, E.df - 2 * rim);
switch I.type
    case 'bore'
        I.d = tidy(E.df / 3);
    case 'hub'
        [I.d, I.L] = deal(hub, gear.L);
    case 'rim'
        I.t = rim;
    case 'web'
        I.t = gbd.cad.rule('web_ratio') * gear.L;
        for need = {'hub', 'rim'}
            if isempty(one(need{1}))
                E = gbd.cad.edit.add(E, need{1});
            end
        end
    case 'holes'
        hub = one('hub');
        rim = one('rim');
        if ~isempty(hub) && ~isempty(rim)
            [lo, hi] = deal(hub.d / 2, E.df / 2 - rim.t);
        else
            [lo, hi] = deal(bore.d / 2, E.df / 2);
        end
        [I.n, I.d2, I.a] = deal(6, tidy(lo + hi), 0);
        k = gbd.cad.edit.rule('hole_bridge');
        most = min(2 * min(I.d2 / 2 - lo, hi - I.d2 / 2) / (1 + 2 * k), I.d2 * sin(pi / I.n) / (1 + k));
        I.d = floor(2 * most) / 2;
    case 'keyway'
        r = keyRow(bore.d);
        if isempty(r)
            r = struct('b', tidy(bore.d / 4), 't2', tidy(bore.d / 12));
        end
        [I.b, I.t, I.a] = deal(r.b, r.t2, 90);
    case 'chamfer'
        I.c = gbd.cad.rule('shaft_edge_chamfer');
        taken = any(strcmp({E.items.type}, 'chamfer') & strcmp({E.items.side}, 'start'));
        I.side = side;
        if isempty(side)
            I.side = pick(taken, 'end', 'start');
        end
end
end

function [j, side] = freeCorner(E, S, type, j, on, side)
% The end of step j, or without one asked for the first of any step, where the item fits.
want = pick(strcmp(type, 'chamfer'), 'edge', 'root');
steps = find(strcmp({E.items(S.k).type}, 'step'));
if ~isempty(on)
    steps = [j, steps(steps ~= j)];
end
sides = {'start', 'end'};
if ~isempty(side)
    sides = {side};
end
for q = steps
    for e = sides
        here = strcmp({E.items.on}, E.items(S.k(q)).id) & strcmp({E.items.side}, e{1});
        beside = q - 1 + 2 * strcmp(e{1}, 'end');
        teeth = strcmp(want, 'root') && beside >= 1 && beside <= S.n && strcmp(E.items(S.k(beside)).type, 'teeth');
        if strcmp(cornerOf(S, q, e{1}), want) && ~any(here & strcmp({E.items.type}, type)) && ~teeth
            [j, side] = deal(q, e{1});
            return
        end
    end
end
side = sides{1};
end

function x = tidy(x)
% To whole or half millimetres.
x = max(round(2 * x) / 2, 0.5);
end

function x = pick(tf, a, b)
if tf
    x = a;
else
    x = b;
end
end
