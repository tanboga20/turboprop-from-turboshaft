function Y = site(res, opt)
%SITE Where a finished reduction gearbox can drive its accessories from.
%   Y = gbd.agb.site(res)
%   Y = gbd.agb.site(res, opt)
%
%   res is a gbd.run result; its selected design is read, never changed. opt.tunnel_mm is the
%   radius about the engine shaft that the engine needs on the rear face [mm]; [] or left
%   out: that of the engine where one is known (rule tunnel_<engine> of gbd.agb.rules), else
%   half the input shaft and gap_tunnel are taken and a finding says so.
%
%   Frame: that of gbd.cad.partPlan. z is the propeller axis, z = 0 the rear face of the
%   gearbox (engine side); the front face is the end of the nose about the propeller shaft;
%   the offset input axis lies at [0 a]. Lengths in mm. The faces, the nose and the places of
%   the bearings are those of the parts (gbd.cad.partPlan with no bearing selected).
%
%   Y has the fields
%     ok         true with a design; without one the lists are empty
%     arch       architecture code
%     takeoffs   struct array, the shafts that can carry a drive gear:
%       id       'in' the input shaft, 'mid' the intermediate shaft (M1), 'idler_a' and
%                'idler_b' the two idler shafts (M3), 'prop' the propeller shaft
%       n        speed at n_out_rpm, by the tooth counts [rpm]
%       rot      +1 turns with the engine output shaft, -1 against it
%       xy       its axis
%       side     the face it is reached from, 'rear' or 'front'
%       d_o, d_i its outer diameter and its bore
%       T        its torque at the design torque of the engine [N·m]
%       z        the end of its last bearing on that face, or the plane free before the ring
%                that keeps its liner (gbd.cad.plan.holdFree): behind the rear face (z <= 0)
%                where a bearing stands in a boss outside the rear wall
%       ahead    how far z stands before that bearing: the ring, the heads of its screws and
%                the space before them, 0 without such a ring
%       room     from z to the propeller flange, for a shaft reached from the front; Inf at the
%                rear
%       direct   true when an accessory can sit on its end
%       drive    how the accessory gearbox takes the power: 'own' (the shaft ends there: a
%                splined quill turns a drive shaft with its own bearings), 'shaft' (the shaft
%                runs on through the box and carries the drive gear itself) or 'sleeve' (it
%                floats: the drive gear is on a sleeve with its own bearings)
%       floating true for the input shaft of M2 and M4: it has no bearing in the gearbox, a
%                gear on it needs bearings of its own
%       part     its key in gbd.arch.parts(res).shafts
%       gears    the gears of the gearbox on it that an accessory gear can mesh with: mesh
%                (its key in gbd.arch.parts(res).meshes), gear (1 or 2 of the mesh), z, mn,
%                beta [deg], b, d, xy, driven (true when its mesh drives it: an accessory
%                gear then loads the free flank of its teeth), w (its tooth load per face
%                width [N/mm]), S_F (its tooth root safety) and Y_S (its stress correction
%                factor, gbd.calc.gearpair.rootFormB)
%     keep       struct array, circles no accessory may enter: xy, r, side, what_tr, what_en
%     mount      the face the accessory gearbox is bolted to by default: 'rear', and 'front'
%                for M2 and M4, whose rear face has the engine in front of it
%     face       z of the faces, a struct with rear and front
%     nose       the nose in front, a struct with D, length and ribs, the length of the ribs that
%                tie it to the front wall, from that wall on (0 without)
%     bosses     rows [x y D z]: the bearing bosses that stand out of the rear face, z their
%                end (below 0)
%     outline    the gearbox seen along z, circles [x y D] (gbd.cad.hullOutline)
%     flange     how far its joint flange stands out of that outline: it follows the bolts of the
%                housing (gbd.cad.plan.jointSize)
%     published_tr, published_en   where the engine itself drives its accessories from; ''
%                for an engine of the user
%     findings   gbd.calc.warn list: tunnel_unknown, floating, front_room (little room between
%                the front face and the propeller flange), bevel
%                (the PT6A takes a bevel drive with radial pads, the app one with parallel
%                axes), no_design
%   gbd.agb.takeoffCheck tells whether the gear and the shaft of a take-off carry the extra
%   load. The hub of the propeller is not known: the circle in front is that of the
%   propeller flange (flange_d_ratio of gbd.cad.rule) and gap_tunnel.

rules = gbd.agb.rules();
GAP = rules.gap_tunnel;                     % mm about the input shaft and the flange
none = struct('id', {}, 'n', {}, 'rot', {}, 'xy', {}, 'side', {}, 'd_o', {}, 'd_i', {}, 'T', {}, 'direct', {}, ...
    'z', {}, 'ahead', {}, 'room', {}, 'drive', {}, 'floating', {}, 'part', {}, 'gears', {});
Y = struct('ok', false, 'arch', '', 'takeoffs', none, 'keep', struct('xy', {}, 'r', {}, 'side', {}, ...
    'what_tr', {}, 'what_en', {}), 'mount', '', 'face', struct('rear', 0, 'front', NaN), ...
    'nose', struct('D', NaN, 'length', NaN, 'ribs', 0), 'bosses', zeros(0, 4), ...
    'outline', zeros(0, 3), 'flange', gbd.cad.rule('housing_flange_width'), 'published_tr', '', 'published_en', '', 'findings', gbd.calc.warn());
P = gbd.arch.parts(res);
if isempty(P.arch)
    Y.findings = finding('no_design', 'warning', {}, {});
    return
end
L = gbd.cad.plan.widened(res).R.best;
in = res.R.in;
n = in.n_PT;
T = in.T_PT;
prop = [0 0];
switch P.arch
    case 'M0'
        i = L.t.z2 / L.t.z1;
        input = [0, L.s.g.a];
        d_in = L.inp.sh.d_o;
        t = [takeoff('in', n, 1, input, 'rear', L.inp.sh, T, false, 'inp', gearOf('stage1', 1, input)), ...
            takeoff('prop', n / i, -1, prop, 'rear', L.prop.sh, T * i, true, 'prop', gearOf('stage1', 2, prop))];
    case 'M1'
        i = L.t.z2 / L.t.z1;
        input = [0, L.s1.g.a];
        d_in = L.inp.sh.d_o;
        t = [takeoff('in', n, 1, input, 'rear', L.inp.sh, T, false, 'inp', gearOf('stage1', 1, input)), ...
            takeoff('mid', n / i, -1, prop, 'rear', L.mid.sh, T * i, true, 'mid', gearOf('stage1', 2, prop))];
    case 'M3'
        [i1, i2] = deal(L.t.z2 / L.t.z1, L.t.z4 / L.t.z3);
        input = [0, L.g.e];
        d_in = L.inp.sh.d_o;
        t = takeoff('in', n, 1, input, 'rear', L.inp.sh, T, false, 'inp', gearOf('stage1', 1, input));
        for side = [1 -1]                   % the idlers of gbd.viz.drawM3, half the power each
            q = [side * L.g.y, L.g.e - L.s1.g.a * cos(L.g.alpha)];
            id = {'idler_b', 'idler_a'};
            t(end + 1) = takeoff(id{1 + (side > 0)}, n / i1, -1, q, 'rear', L.idler.sh, T * i1 / 2, ...
                true, 'idler', [gearOf('stage1', 2, q), gearOf('stage2', 1, q)]); %#ok<AGROW>
        end
        t(end + 1) = takeoff('prop', n / (i1 * i2), 1, prop, 'rear', L.prop.sh, T * i1 * i2, true, 'prop', ...
            gearOf('stage2', 2, prop));
    otherwise                               % M2 and M4, on one axis
        if strcmp(P.arch, 'M2')
            i = (1 + L.t1.zr / L.t1.zs) * (1 + L.t2.zr / L.t2.zs);
        else
            i = 1 + L.t.zr / L.t.zs;
        end
        input = prop;
        d_in = L.quill.sh.d_o;
        t = [takeoff('prop', n / i, 1, prop, 'front', L.prop.sh, T * i, false, 'prop', []), ...
            takeoff('in', n, 1, input, 'rear', L.quill.sh, T, false, 'quill', [])];
        [t(2).floating, t(2).drive] = deal(true, 'sleeve');
        Y.findings(end + 1) = finding('floating', 'info', {}, {});
end
Q = gbd.calc.shared.designPlan(res);
[Y.face.front, Y.nose, Y.bosses, Y.flange] = shape(Q, rules.boss);
for k = 1:numel(t)
    front = strcmp(t(k).side, 'front');
    t(k).z = Y.face.front;
    if ~front
        on = vecnorm(Y.bosses(:, 1:2) - t(k).xy, 2, 2) < 1e-6;
        t(k).z = min([0; Y.bosses(on, 4)]);
    end
    for h = [Q.layout.liners.hold]
        if h.side == 2 * front - 1 && norm(h.xy - t(k).xy) < 1e-6
            t(k).z = gbd.cad.plan.holdFree(h);
            t(k).ahead = abs(t(k).z - h.ring.z(2 - front));
        end
    end
    if front
        p = Q.parts(strcmp({Q.parts.id}, 'prop_shaft'));
        flange = p.surfaces(strcmp({p.surfaces.type}, 'flange_face')).z1;
        flange = flange + p.instances(1).t(3) - p.params(strcmp({p.params.name}, 'flange_t')).value;
        t(k).room = flange - t(k).z;
        Y.findings(end + 1) = finding('front_room', 'info', {round(t(k).room)}, {in.prop_overhang});
    end
end
Y.ok = true;
Y.arch = P.arch;
Y.takeoffs = t;
Y.mount = 'rear';
if any(strcmp(P.arch, {'M2', 'M4'}))
    Y.mount = 'front';
end
Y.outline = unique([prop, L.env.D_z; input, L.env.D_z], 'rows', 'stable');

% keep-out circles: the engine behind, the propeller in front
r = d_in / 2 + GAP;
known = 'tunnel_';
if isfield(res.params, 'engine_id') && ~isempty(res.params.engine_id)      % none chosen: []
    known = ['tunnel_' char(string(res.params.engine_id))];
end
if nargin > 1 && isfield(opt, 'tunnel_mm') && ~isempty(opt.tunnel_mm)
    r = opt.tunnel_mm;
elseif isfield(rules, known)
    r = rules.(known);
else
    Y.findings(end + 1) = finding('tunnel_unknown', 'warning', {r}, {});
end
r_flange = gbd.cad.rule('flange_d_ratio') * L.prop.sh.d_o / 2 + GAP;
Y.keep = [circle(input, r, 'rear', 'engine'), circle(prop, r_flange, 'front', 'propeller')];

% the take-off of the engine itself
if isfield(res.params, 'engine_id') && isfield(gbd.ui.str('tr'), ['agbsite_place_' char(res.params.engine_id)])
    text = gbd.calc.shared.say(['agbsite_place_' char(res.params.engine_id)]);
    [Y.published_tr, Y.published_en] = deal(text{:});
    if strcmp(res.params.engine_id, 'pt6a_1971')
        Y.findings(end + 1) = finding('bevel', 'info', {}, {});
    end
end

    function g = gearOf(key, k, xy)
        % The gear k of the mesh key, for an accessory gear on its teeth.
        m = P.meshes(strcmp({P.meshes.key}, key));
        G = gbd.calc.gearpair.geometry(struct('z1', m.z1, 'z2', m.z2, 'mn', m.mn, 'alpha_n', m.alpha_n, ...
            'beta', m.beta, 'b', m.b, 'x1', 0, 'x2', 0, 'internal', false, 'haP', 1, 'hfP', 1.25, ...
            'rhofP', 0.38, 'aw', [], 'da1', [], 'da2', []));
        [G.hfP, G.rhofP] = deal(1.25, 0.38);
        F = gbd.calc.gearpair.rootFormB(G, k);
        z = [m.z1, m.z2];
        d = [G.d1, G.d2];
        S_F = [m.ref.r.S_F1, m.ref.r.S_F2];
        g = struct('mesh', key, 'gear', k, 'z', z(k), 'mn', m.mn, 'beta', m.beta, 'b', m.b, 'd', d(k), ...
            'xy', xy, 'driven', k == 2, 'w', m.ref.r.Ft / m.b, 'S_F', S_F(k), 'Y_S', F.Y_S);
    end
end

function t = takeoff(id, n, rot, xy, side, sh, T, direct, part, gears)
t = struct('id', id, 'n', n, 'rot', rot, 'xy', xy, 'side', side, 'd_o', sh.d_o, 'd_i', sh.d_i, 'T', T, ...
    'direct', direct, 'z', 0, 'ahead', 0, 'room', Inf, 'drive', 'shaft', 'floating', false, 'part', part, 'gears', gears);
if direct
    t.drive = 'own';
end
end

function [front, nose, bosses, flange] = shape(Q, metal)
% The front face, the nose, the bosses behind the rear face and the width of the joint flange of
% the part plan Q, with so much metal about a bearing [mm].
z = Q.layout.cast.zones(end, :);                     % the nose in front, [z0 z1 D]
front = z(2);
nose = struct('D', z(3), 'length', z(2) - z(1), 'ribs', 0);
for h = [Q.layout.liners.hold]
    if h.side > 0               % the screws of the ring before a liner, and the collar round that
        nose.D = max([nose.D, h.pad.D, h.ring.D_o + 2 * ...     % ring a box stands on
            (gbd.cad.rule('running_clearance') + gbd.cad.rule('housing_wall'))]);
    end
end
if isfield(Q.layout.cast, 'ribs') && ~isempty(Q.layout.cast.ribs) && Q.layout.cast.ribs.n > 0
    nose.ribs = min(Q.layout.cast.ribs.L, nose.length);
end
flange = gbd.cad.rule('housing_flange_width');
for p = Q.parts(startsWith({Q.parts.id}, 'housing_'))
    flange = max([flange, p.params(strcmp({p.params.name}, 'flange_w')).value]);
end
bosses = zeros(0, 4);
for p = Q.parts(startsWith({Q.parts.id}, 'brg_'))
    for q = reshape(p.instances, 1, [])
        if q.t(3) < 0
            bosses(end + 1, :) = [q.t(1:2), p.bearing.D + 2 * metal, q.t(3)]; %#ok<AGROW>
        end
    end
end
for h = [Q.layout.liners.hold]
    if h.side < 0
        bosses(end + 1, :) = [h.xy, h.pad.D, gbd.cad.plan.holdFree(h)]; %#ok<AGROW>
    end
end
% one boss an axis: the deepest end, the largest bearing
[~, ~, g] = unique(round(bosses(:, 1:2), 6), 'rows', 'stable');
bosses = cell2mat(arrayfun(@(k) [bosses(find(g == k, 1), 1:2), max(bosses(g == k, 3)), min(bosses(g == k, 4))], ...
    reshape(1:max([g; 0]), [], 1), 'UniformOutput', false));
bosses = reshape(bosses, [], 4);
end

function k = circle(xy, r, side, what)
text = gbd.calc.shared.say(['agbsite_keep_' what]);
k = struct('xy', xy, 'r', r, 'side', side, 'what_tr', text{1}, 'what_en', text{2});
end

function w = finding(code, severity, args, doArgs)
w = gbd.calc.warn(code, '', severity, gbd.calc.shared.say(['agbsite_' code], args{:}), ...
    gbd.calc.shared.say(['agbsite_' code '_do'], doArgs{:}));
end
