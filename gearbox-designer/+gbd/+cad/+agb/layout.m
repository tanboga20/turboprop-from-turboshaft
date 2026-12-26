function L = layout(P, res)
%LAYOUT The places along the axes of everything in the accessory gearbox.
%   L = gbd.cad.agb.layout(P, res): P the part plan of the reducer (gbd.cad.partPlan), res its
%   result with the accessory gearbox res.agb (gbd.agb.run). Lengths in mm.
%
%   s runs along the shafts from the bearing side next to the reducer (s = 0) to the far one
%   (s = depth), as in the sizes of gbd.agb.sizeTrain. The walls stand outside the bearings, from
%   -wall to 0 and from depth to depth + wall. In the frame of the assembly z = z_face + dir (s +
%   wall): dir is -1 for a box behind the reducer and 1 for one in front of it, z_face its outer
%   face on the side of the reducer.
%   The box is set against the bearing boss of the shaft that drives it. A boss of the reducer
%   that stands out further within the outline of the box pushes it away as far as that boss.
%
%   L has the fields
%     dir, z_face, wall, depth, front (true in front of the reducer), joint (s of the parting
%               plane: the inner end of the far bearings)
%     Z         a function: z of the places s
%     circles   the outline of the box, rows [x y D] (gbd.agb.run, housing.circles)
%     take      the take-off: part (its id in P), xy, d_o, d_i, end (s of the end of that shaft
%               or of its last bearing), z (the same in z), drive, side, R_ring (the spacers on a
%               shaft of the reducer that runs through the box), collar ([s R]: how far the
%               shoulder that holds that bearing stands into the box and its radius; [end 0]
%               where the shaft has none there)
%     shaft     struct array, the shafts of B.W in their order: name, acc, xy, d, own (false for
%               the shaft of the reducer), brg (1x2: the bearings of gbd.agb.bearings), at (2x2,
%               their first and last s), gears (numbers in B.W.gears, by s), g (their first and
%               last s), root (which of these is cut on the shaft, the one with the smallest
%               root circle; 0 for none), ends ([s0 s1] of the shaft), pad ([] or the pad)
%     A pad has: k (the accessory), far (true on the far side), f (gbd.agb.padFace), seal (d, D,
%               b), out (its face over the outer face of the wall), face (s of its face), tip (s
%               of the end of the shaft)

B = res.agb;
r = gbd.agb.rules();
t = B.takeoff;
W = B.W;
w = r.wall;
L = struct('dir', -1, 'z_face', 0, 'wall', w, 'depth', B.depth, 'front', strcmp(t.side, 'front'), 'joint', NaN, ...
    'Z', [], 'circles', B.housing.circles, 'take', [], 'shaft', []);
[id, end_] = takeoffPart(P, t);
if L.front
    L.dir = 1;
    L.z_face = max([end_, holdsOn(P, 1, t.xy)]);
else
    L.z_face = min([end_; bossesUnder(P, L.circles, r)]) - B.standoff;
end
L.Z = @(s) L.z_face + L.dir * (s + w);
S = @(z) (z - L.z_face) / L.dir - w;
q = P.parts(strcmp({P.parts.id}, id));
bore = q.params(strcmp({q.params.name}, 'd_i')).value;
L.take = struct('part', id, 'xy', t.xy, 'd_o', t.d_o, 'd_i', bore, 'end', S(end_), 'z', end_, 'drive', t.drive, 'side', t.side, ...
    'R_ring', t.d_o / 2 + max(3, 0.05 * t.d_o), 'collar', [S(end_), 0]);
if L.front
    [z, R] = collarOf(q, end_, t.d_o / 2);
    L.take.collar = [S(z), R];
end

edge = (B.depth - B.L) / 2;
none = struct('name', '', 'acc', 0, 'xy', [0 0], 'd', NaN, 'own', true, 'brg', [], 'at', nan(2), 'gears', [], ...
    'g', zeros(0, 2), 'root', 0, 'ends', [NaN NaN], 'pad', []);
L.shaft = repmat(none, 1, numel(W.shafts));
inner = Inf;
for j = 1:numel(W.shafts)
    c = W.shafts(j);
    x = none;
    [x.name, x.acc, x.xy, x.d, x.own] = deal(c.name, c.acc, c.xy, c.d, B.shafts(j).own);
    on = find([W.gears.shaft] == j);
    mid = edge + B.planes.x([W.gears(on).plane]);
    [mid, o] = sort(mid);
    x.gears = on(o);
    x.g = reshape(mid, [], 1) + reshape([W.gears(x.gears).b], [], 1) / 2 * [-1 1];
    if x.own
        x.brg = B.shafts(j).b.brg;
        x.at = [edge; edge + B.L] + [x.brg.B].' / 2 * [-1 1];
        x.ends = [x.at(1, 1), x.at(2, 2)];
        inner = min(inner, x.at(2, 1));
        if ~isempty(x.gears)
            [~, x.root] = min(([W.gears(x.gears).z] - 2.5) .* [W.gears(x.gears).mn]);
        end
    end
    if c.acc > 0
        x.pad = padOf(c.acc, (c.side > 0) == ~L.front, x.d);
        x.ends(1 + x.pad.far) = x.pad.tip;
    end
    L.shaft(j) = x;
end
L.joint = min(inner, B.depth + w - gbd.cad.rule('housing_flange_t') - 1);

    function p = padOf(k, far, d)
        f = B.duties(k).face;
        T = gbd.agb.data('seals');
        i = find(T.d_mm == d, 1);
        seal = struct('d', d, 'D', d + 15, 'b', 10, 'known', false);
        if ~isempty(i)
            seal = struct('d', d, 'D', T.D_mm(i), 'b', T.b_mm(i), 'known', true);
        end
        out = seal.b + f.pilot_depth;
        face = -w - out;
        tip = face + f.shaft_back;
        if far
            face = B.depth + w + out;
            tip = face - f.shaft_back;
        end
        p = struct('k', k, 'far', far, 'f', f, 'seal', seal, 'out', out, 'face', face, 'tip', tip);
    end
end

function [z, R] = collarOf(p, z0, r)
% How far the shaft p of radius r is thicker beyond z0, in front of its flange, and its radius
% there; [z0, 0] where it is not.
q = vertcat(p.profile.p);
q(:, 2) = q(:, 2) + p.instances(1).t(3);
flange = p.surfaces(strcmp({p.surfaces.type}, 'flange_face'));
back = Inf;
if ~isempty(flange)
    back = flange(1).z1 + p.instances(1).t(3) - gbd.cad.rule('flange_t');
end
q = q(q(:, 1) > r + 1e-6 & q(:, 2) > z0 + 1e-6 & q(:, 2) < back - 1e-6, :);
[z, R] = deal(z0, 0);
if ~isempty(q)
    [z, R] = deal(max(q(:, 2)), max(q(:, 1)));
end
end

function [id, z] = takeoffPart(P, t)
% The part of the reducer the box is driven from, and the end of its last bearing on that side:
% behind the reducer no further in than the rear face.
offset = ~any(strcmp({P.parts.id}, 'quill'));
switch t.id
    case 'in'
        id = 'quill';
        if offset
            id = 'pinion';
        end
    case 'mid'
        id = 'mid_shaft';
    case 'prop'
        id = 'prop_shaft';
    otherwise
        id = 'idler_pinion';
end
if strcmp(t.side, 'front')
    z = P.layout.walls(strcmp({P.layout.walls.name}, 'front')).z;
    return
end
z = 0;
for p = P.parts(startsWith({P.parts.id}, 'brg_'))
    for q = reshape(p.instances, 1, [])
        if norm(q.t(1:2) - t.xy) < 1e-6
            z = min(z, q.t(3));
        end
    end
end
end

function z = bossesUnder(P, C, r)
% The ends of the bearing bosses of the reducer that lie under the outline of the box or under its
% joint flange, with the rings that keep their liners; [] for none.
z = zeros(0, 1);
a = (0:359) * pi / 180;
n = [cos(a); sin(a)];
h = max(C(:, 1:2) * n + C(:, 3) / 2, [], 1) + gbd.cad.rule('housing_flange_width');
for p = P.parts(startsWith({P.parts.id}, 'brg_'))
    for q = reshape(p.instances, 1, [])
        apart = max(q.t(1:2) * n - h) - p.bearing.D / 2 - r.boss;
        if q.t(3) < 0 && apart < 0
            z(end + 1, 1) = q.t(3); %#ok<AGROW>
        end
    end
end
for q = [P.layout.liners.hold]
    if q.side < 0 && max(q.xy * n - h) - q.pad.D / 2 < 0
        z(end + 1, 1) = gbd.cad.plan.holdFree(q); %#ok<AGROW>
    end
end
end

function z = holdsOn(P, side, xy)
% The planes free before the rings that keep the liners of one shaft on a side of the reducer.
z = zeros(1, 0);
for h = [P.layout.liners.hold]
    if h.side == side && norm(h.xy - xy) < 1e-6
        z(end + 1) = gbd.cad.plan.holdFree(h); %#ok<AGROW>
    end
end
end
