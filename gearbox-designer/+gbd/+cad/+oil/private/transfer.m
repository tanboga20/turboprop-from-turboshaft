function [S, why] = transfer(D, V, Q, f_need)
%TRANSFER How the oil gets from the housing into a turning planet carrier.
%   [S, why] = transfer(D, V, Q, f_need): D the sizes of the carrier (data of
%   gbd.cad.oil.jets), V the room of the parts (bodies), Q the flow of the carrier [L/min],
%   f_need [Hz] what the lowest natural frequency of anything that stands free has to reach.
%   Lengths in mm in the frame of the assembly; the carrier turns about the z axis through
%   [0 0]. S is [] where neither way has room, and why names the shorter one ('sleeve').
%
%   A sleeve that stands still passes the oil through an annular groove into drillings of the
%   carrier. Piston rings on both sides of the groove seal it (not modelled). Four places:
%     'bore'  inside the bore of plate A, bolted to the wall behind the carrier. The oil then
%             flows outwards on its whole way, which the turning helps. Where a shaft goes
%             through the wall there, the drilling in the wall ends farther out, and a turned
%             groove in the face of the foot leads the oil in to the drilling of the sleeve
%     'hub'   round the hub of plate B, bolted to the wall ahead of the carrier. Taken where
%             a bearing or another part fills the room behind plate A. Between hub and wall it
%             goes round the coupling to the propeller shaft, so it is as long as that. It is
%             wide and thick, and it may be as long as its natural frequency allows (stands)
%     'rim'   round the rim of plate B, bolted to the same wall. A coupling with diaphragms is
%             bolted to the face of plate B, which then has no hub. The oil flows inwards from the
%             rim, against the turning: the groove needs the pressure for that
%     'seat'  inside the bore of plate A as well, but on the end of a bearing seat that stands
%             between the wall and the carrier. Taken where a ring gear covers the rim of plate B
%             too. The sleeve is a plain ring on the shoulder of the liner of this bearing. The oil
%             comes with that of the bearing: where it reaches the groove round the liner, a hole
%             runs on inwards and one along the axis into the sleeve. In the shoulder there has to
%             be room for a hole in which the oil is no faster than v_line. The oil of the bearing
%             leaves the sleeve through its drain and its open end
%   A sleeve round the hub or the rim is wide, and its wall has to be as thick as the drilling along
%   it needs. It is of steel, or of aluminium with a ring of steel shrunk into it, which holds the
%   groove and faces the carrier: a counter face of piston rings has to be hard. The app takes the
%   lighter one of those that hold (lightest). The reduction gearbox of the PT6A has such a pair, a
%   housing of magnesium with a liner of cast iron (SAE 710433). There it seized on cold starts, as the
%   housing shrank more than the shaft. So the gap to the carrier is wider here by what the bore of
%   the ring loses in the cold.
%   Fields of S:
%     type, wall (row of V.walls), z_wall the face it sits on: that of the wall or the end of the
%                 liner
%     profile     rows [r z] of its section, z_groove, w_groove, r_groove [bottom, open side]
%     r_axial, d_axial   the drilling along the axis that leads from the wall to the groove
%     r_wall      radius of the drilling in the wall, larger than r_axial only with face
%     face        [r_in r_out depth] of the groove in the face of the foot, [] without one
%     r_feed      radius at which the oil enters the carrier
%     r_root      radius of the hub at the bottom of its teeth or of the oil groove round them, NaN
%                 where the sleeve is not round the hub
%     d_drill     bore of the drillings from the groove to the plate
%     d_feed      bore of the first of them, from the outside of the hub to its middle: there the hub
%                 is only as long as the groove needs, not as thin as its wall. d_drill where the way
%                 has one point
%     turn        [rad] how far this one and the drilling along the axis lie beside the pin they feed.
%                 A flexible pin has a boss on plate B that stands round the hub, and the tool goes past it
%     d_plate     bore of those that run outwards in the plate: there is more metal round them
%                 than in a thin hub
%     way         rows [r z]: the way in the carrier from the groove to its plate; the last z
%                 is the plane of the plate in which the drillings run outwards
%     side        1 when the wall lies ahead of the carrier, -1 behind it
%     drain       rows [z d]: the holes through the lowest place of the sleeve, through which the
%                 oil of the bearing in the wall leaves the room inside it; empty without room
%     ring        the ring of steel in a sleeve of aluminium, [] in one of steel: t its thickness, z
%                 its two ends, profile its section, loss what its bore loses in the cold [mm on the
%                 radius], seat its fit (gbd.cad.plan.linerSize), loss and seat empty until it is chosen
%     kg          mass without its holes [kg], for the choice
%     liner, inlet   for the type 'seat' the row of V.liners it stands on and [z d], the place and
%                 the bore of the hole from the outside of this liner in to r_axial; 0 and [] for
%                 the others

FAR = 40;                                  % a wall farther behind the carrier is not beside it, mm (app assumption)
size_ = @(id) gbd.cad.oil.size(id);
c = gbd.cad.rule('running_clearance');
[land, groove, gap] = deal(size_('steel_land'), size_('groove_depth'), size_('sleeve_gap'));
S = [];
why = 'sleeve';
xy = vertcat(V.shell.p);
far = max(hypot(xy(:, 1), xy(:, 2)));                      % the drilling in the wall may be as long
bore = max([size_('drill_min'), sqrt(4 * Q / 6e4 / (pi * size_('v_line'))) * 1e3, far / size_('drill_ratio')]);
bore = ceil(bore / 0.5 - 1e-9) * 0.5;
flow = ceil(sqrt(4 * Q / 6e4 / (pi * size_('v_line'))) * 1e3 / 0.5 - 1e-9) * 0.5;
drill = min(size_('drill_min'), floor((D.tc - 2 * land) / 0.5) * 0.5);
if drill < 2
    return
end

% ---- inside the bore of plate A
k = find([V.walls.z1] <= D.z + 1e-6, 1, 'last');
if ~isempty(k) && D.z - V.walls(k).z1 <= FAR && ~any(onAxis(V, k))
    S = inBore(D, V, k, [], bore, flow, drill, c);         % farther away the wall is not beside the carrier
end

% ---- round plate B
if isempty(S)
    S = lightest(@(ring) roundHub(D, V, bore, c, f_need, ring));
end
if isempty(S)
    S = lightest(@(ring) roundRim(D, V, bore, c, f_need, ring));
end

% ---- inside the bore of plate A again, on the seat of a bearing
if isempty(S) && ~isempty(k) && any(onAxis(V, k))
    S = inBore(D, V, k, V.bores(onAxis(V, k)), bore, flow, drill, c);
end
end

function S = inBore(D, V, k, seat, bore, flow, drill, c)
% The sleeve inside the bore of plate A, [] without room. It stands on the wall k behind the
% carrier or, with seat, on the end of the bearing seats of this wall. flow: the bore the oil
% needs.
LIP = 1.5;                                 % thinnest edge of steel beside a groove, mm
size_ = @(id) gbd.cad.oil.size(id);
[land, groove, gap] = deal(size_('steel_land'), size_('groove_depth'), size_('sleeve_gap'));
S = [];
[face, open_] = deal(V.walls(k).z1, V.walls(k).open);
[type, on, inlet] = deal('bore', 0, []);
if ~isempty(seat)
    [type, edge] = deal('seat', gbd.cad.rule('liner_land'));
    face = max([seat.z1]);
    on = find(arrayfun(@(q) norm(q.xy) < 1e-6 && q.z0 < face - 1e-6 && q.z1 > face - 1e-6, V.liners));
    if numel(on) ~= 1 || V.liners(on).closed || max(abs([V.liners(on).z1, V.liners(on).flange(2)] - face)) > 1e-6
        return                                             % no even face of steel at the end of the seat
    end
    q = V.liners(on);
    inlet = max(flow, gbd.cad.rule('liner_drill'));        % the hole in its shoulder, as near to the groove as it may be
    ends = q.flange + [1, -1] * (edge + inlet / 2);
    if ends(1) > ends(2) + 1e-9
        return
    end
    inlet = [min(max(q.oil, ends(1)), ends(2)), inlet];
    behind = [V.holds; V.retainers];
    if any(hypot(behind(:, 1), behind(:, 2)) < 1e-6 & behind(:, 3) < D.z & behind(:, 4) > face + 1e-6)
        return                                             % the ring or the cover of the bearing is there
    end
end
r = D.r_bore - gap;
central = hypot(V.turning(:, 1), V.turning(:, 2)) < 1e-6;
if any((central | isempty(seat)) & V.turning(:, 3) < D.z - 1e-6 & V.turning(:, 4) > face + 1e-6 & V.turning(:, 5) >= r)
    return                                                 % something turns between the foot and the plate
end
foot = min(5, D.z - face - c);
last = min(D.z + D.tc, D.zP - c);
inside = central & V.turning(:, 3) < last + c - 1e-6 & V.turning(:, 4) > face - c & V.turning(:, 5) < r;
shaft = max([0; V.turning(inside, 5)]);
d = min(bore, floor((r - groove - 2 * land - shaft - c) / 0.5) * 0.5);
while drill >= 2 && foot >= 3 && d >= 3
    w = drill + 1;
    z = min(D.z + D.tc / 2, last - LIP - w / 2);
    if z - drill / 2 - LIP < D.z
        drill = drill - 0.5;                               % a thin plate takes a smaller one
        continue
    end
    axial = r - groove - land - d / 2;
    ri = axial - d / 2 - land;
    [r_wall, channel, under, drain] = deal(axial, [], zeros(0, 2), zeros(0, 2));
    if ~isempty(seat)
        % a plain ring on the shoulder of the liner, whose holes keep clear of its groove and its bore
        axial = min(axial, q.R - q.groove(2) - edge - d / 2);
        [ri, r_wall, rim] = deal(axial - d / 2 - land, axial, r);
        if d < flow || ri < shaft + c || axial - d / 2 < q.ri + edge
            return
        end
        out = min(12, floor(D.z - face - 2 * land));       % between the liner and the plate, 12 mm as in drainOf
        if out >= 4
            drain = [(face + D.z) / 2, out];
        end
    elseif axial < shaft + c + V.w + bore / 2 - 1e-9       % the drilling in the wall keeps clear of the shaft
        r_wall = ceil((shaft + c + V.w + bore / 2) / 0.5 + 1) * 0.5;
        channel = [axial - d / 2, r_wall + bore / 2, foot / 2];
        if channel(1) < open_ + 1
            return
        end
        under = [channel(1), face; channel(1), face + channel(3); channel(2), face + channel(3); channel(2), face];
    end
    if isempty(seat)
        rim = max(r + 10, r_wall + bore / 2 + 2 * land);
    end
    S = struct('type', type, 'wall', k, 'z_wall', face, 'profile', ...
        [ri face; under; rim, face; repmat([rim, face + foot; r, face + foot], isempty(seat), 1); r, z - w / 2; ...
        r - groove, z - w / 2; r - groove, z + w / 2; r, z + w / 2; r, last; ri, last], 'z_groove', z, 'w_groove', w, ...
        'r_groove', [r - groove, r], 'r_axial', axial, 'd_axial', d, 'r_wall', r_wall, 'face', channel, ...
        'r_feed', D.r_bore, 'r_root', NaN, 'd_drill', drill, 'd_plate', drill, 'd_feed', drill, 'turn', 0, 'way', [D.r_bore, z], 'side', -1, 'drain', drain, ...
        'liner', on, 'inlet', inlet, 'ring', [], 'kg', NaN);
    return
end
end

function S = lightest(shape)
% The lighter one of two sleeves, [] without room for either: of steel, or of aluminium with a ring of
% steel in it. shape(ring) gives the sleeve, with ring [] that of steel. The ring stays tight at the
% hottest and does not overload the aluminium in the cold, or this sleeve does not count
% (gbd.cad.plan.linerSize, the rules of the liners in the housing), also not beside the drilling along the
% sleeve: a round hole raises the stress to 3 sigma_t - sigma_r (Kirsch), and that has to stay below the
% yield strength in the cold. The bore of the ring is finished in the sleeve.
% When it is cold the aluminium presses it together, and the carrier of steel does not follow.
size_ = @(id) gbd.cad.oil.size(id);
S = shape([]);
ring = struct('t', size_('groove_depth') + size_('steel_land'), 'z', [], 'profile', [], 'loss', 0, 'seat', []);
for k = 1:2                                                % the fit needs the shape, the gap in it the fit
    A = shape(ring);
    if isempty(A)
        return
    end
    D = 2 * min(A.ring.profile(:, 1));
    [body, steel] = deal(gbd.mat.physics('6061'), gbd.therm.elastic('carb_steel'));
    steel.alpha = gbd.therm.material('carb_steel').alpha;
    w = max(A.profile(:, 1)) - D / 2 - ring.t;
    q = gbd.cad.plan.linerSize(D, w, ring.t, body);
    if ~q.ok
        return
    end
    T = [20; gbd.cad.rule('liner_T_cold')];
    s = gbd.therm.seat([D, q.D_out], q.D_out + 2 * w, q.fit, struct('inner', T, 'outer', T), struct('inner', steel, 'outer', body));
    ring.loss = max(s.dD_in(1, :) - s.dD_in(2, :)) / 2e3;  % µm of the diameter to mm of the radius
    ring.seat = q;
    [a, b, r] = deal(q.D_out / 2, q.D_out / 2 + w, A.r_axial - A.d_axial / 2);
    peak = max(s.p(2, :)) * a^2 / (b^2 - a^2) * (3 * (1 + b^2 / r^2) - (1 - b^2 / r^2));       % Lamé at the side of the hole
    if peak > gbd.mat.value('6061', 'Rp02', 20)
        return
    end
end
A.ring.seat = q;
if isempty(S) || A.kg < S.kg
    S = A;
end
end

function S = roundHub(D, V, bore, c, f_need, ring)
% The sleeve round the hub of plate B, [] without room. ring: see lightest.
LIP = 1.5;
size_ = @(id) gbd.cad.oil.size(id);
[land, groove, gap] = deal(size_('steel_land'), size_('groove_depth'), size_('sleeve_gap'));
S = [];
drill = min(size_('drill_min'), floor((D.tc - 2 * land) / 0.5) * 0.5);
zB = D.z + 2 * D.tc + D.gap;
k = find([V.walls.z0] >= zB + D.hub_L - 1e-6, 1);
if isempty(k) || ~(D.hub_L > 0)
    return
end
face = V.walls(k).z0;
seat = V.bores(onAxis(V, k));
last = zB + D.hub_L;
open_ = 0;
if ~isempty(seat)
    last = min(last, min([seat.z0]) - c);
    open_ = max([seat.D]) / 2;
end
first = zB + c;
plate = drill;
w = min(drill + 1, last - first - 2 * LIP);
inner = min(D.r_hub, D.a - D.r_pin);                      % thick pins reach in under the hub
root = D.r_shaft;
if ~isempty(D.joint)
    root = D.joint.r + size_('coupling_groove');          % the oil groove round the teeth in its bore
end
drill = min([drill, w - 1, floor((inner - root - 2 * land) / 0.5 + 1e-9) * 0.5]);
if drill < 2
    return
end
z = (first + last) / 2;
way = [D.r_hub, z; (root + inner) / 2, z; (root + inner) / 2, zB - D.tc / 2];
[turn, feed] = besideBoss(D, way, drill, floor((w - 1) / 0.5 + 1e-9) * 0.5);
w = feed + 1;
[r, t, wall] = deal(D.r_hub + gap, 0, land);
if ~isempty(ring)                                          % the wall round a drilling in aluminium, as in the manifold
    [r, t, wall] = deal(r + ring.loss, ring.t, gbd.cad.rule('housing_wall'));
end
beside = V.turning(:, 3) < face & V.turning(:, 4) > zB + D.hub_L + 1e-6 & hypot(V.turning(:, 1), V.turning(:, 2)) < 1e-6;
foot = max([open_ + 1; r + t; V.turning(beside, 5) + c]);      % clear of what turns between hub and wall
bore = max(bore, ceil((face - first) / size_('drill_ratio') / 0.5 - 1e-9) * 0.5);      % drilled along its whole length
axial = max([r + groove + land + bore / 2, open_ + V.w + bore / 2, foot + wall + bore / 2]);
out = axial + bore / 2 + wall + 4;
profile = [r + t, first; out first; out face; foot face];
if foot > r + t + 1e-6
    profile = [profile; foot last; r + t, last];
end
inner = [r, z + w / 2; r + groove, z + w / 2; r + groove, z - w / 2; r, z - w / 2];
if isempty(ring)
    profile = [profile; inner];
else
    [ring.z, ring.profile] = deal([first last], [r first; r + t, first; r + t, last; r last; inner]);
end
[ok, kg] = stands(face - first, [foot, out], f_need, profile, ring);
if ~ok
    return
end
S = struct('type', 'hub', 'wall', k, 'z_wall', face, 'profile', profile, 'z_groove', z, 'w_groove', w, ...
    'r_groove', [r + groove, r], 'r_axial', axial, 'd_axial', bore, 'r_wall', axial, 'face', [], 'r_feed', D.r_hub, 'r_root', root, 'd_drill', drill, 'd_plate', plate, ...
    'd_feed', feed, 'turn', turn, 'way', way, 'side', 1, 'drain', drainOf(last, face), 'liner', 0, 'inlet', [], 'ring', ring, 'kg', kg);
end

function [turn, d] = besideBoss(D, way, least, most)
% How far beside a pin [rad] the drilling from the outside of the hub lies, so that its tool goes past the boss
% of a flexible pin, and its bore d [mm], as wide as there is room, from most down to least. Without a way past
% it the drilling goes through the boss, as wide as least.
%   The drilling in the plate then runs from the foot of this one to the axis of the pin, and enters the pin at the
%   angle beta from the line on which the load does not bend it. Three times the bending stress at
%   that place of the seat, 3 sin(beta) (d_core/d_seat)^3 of that in the core, has to stay below the one of the core:
%   the hole is no weak place of the pin.
CLEAR = 1;                                                 % between tool and boss, mm (app assumption)
[turn, d] = deal(0, most);
if isempty(D.flex) || way(1, 2) - most / 2 > D.flex.z_boss + CLEAR
    return
end
land = gbd.cad.oil.size('steel_land');
for d = most:-0.5:least
    turn = asin((D.flex.r_boss + d / 2 + CLEAR) / D.a);
    r = way(end, 1);
    beta = atan2(r * sin(turn), D.a - r * cos(turn));
    if r * sin(pi / D.N - turn) >= d + land && 3 * sin(beta) * (D.flex.r_core / D.flex.r_seat)^3 <= 1     % clear of the way to the post
        return
    end
end
[turn, d] = deal(0, least);
end

function S = roundRim(D, V, bore, c, f_need, ring)
% The sleeve round the rim of plate B, [] without room. A ring gear beside the carrier may leave
% only a part of the rim free. ring: see lightest.
LIP = 1.5;
size_ = @(id) gbd.cad.oil.size(id);
[land, groove, gap] = deal(size_('steel_land'), size_('groove_depth'), size_('sleeve_gap'));
S = [];
zB = D.z + 2 * D.tc + D.gap;
k = find([V.walls.z0] >= zB + c, 1);
if isempty(k)
    return
end
face = V.walls(k).z0;
first = zB - D.tc;
beside = V.rings(:, 3) < face & V.rings(:, 4) > first - c & hypot(V.rings(:, 1), V.rings(:, 2)) < 1e-6;
first = max([first; V.rings(beside, 4) + c]);
w = zB - first - 2 * LIP;                                  % the groove with its two lips stays on the rim
drill = min([size_('drill_min'), floor((D.tc - 2 * land) / 0.5) * 0.5, floor((w - 1) / 0.5 + 1e-9) * 0.5]);
if drill < 2
    return
end
w = drill + 1;
z = max(first + LIP + w / 2, zB - D.tc / 2);
[r, t, wall] = deal(D.R + gap, 0, land);
if ~isempty(ring)
    [r, t, wall] = deal(r + ring.loss, ring.t, gbd.cad.rule('housing_wall'));
end
bore = max(bore, ceil((face - first) / size_('drill_ratio') / 0.5 - 1e-9) * 0.5);      % drilled along its whole length
axial = max(r + groove + land, r + t + wall * (t > 0)) + bore / 2;
out = axial + bore / 2 + wall;
turns = V.turning(:, 3) < face & V.turning(:, 4) > first - c;
near = hypot(V.turning(:, 1), V.turning(:, 2));
central = turns & near < 1e-6 & V.turning(:, 4) > zB + 1e-6;
if any(V.turning(central, 5) + c > r) || any(near(turns & near > 1e-6) - V.turning(turns & near > 1e-6, 5) < out + c) ...
        || r < V.walls(k).open + 1 || out + c > cavityAt(V, first, face)
    return
end
profile = [r + t, first; out first; out face; r + t, face];
inner = [r, z + w / 2; r + groove, z + w / 2; r + groove, z - w / 2; r, z - w / 2];
if isempty(ring)
    profile = [profile; inner];
else
    [ring.z, ring.profile] = deal([first zB], [r first; r + t, first; r + t, zB; r zB; inner]);
end
[ok, kg] = stands(face - first, [r + t, out], f_need, profile, ring);
if ~ok
    return
end
S = struct('type', 'rim', 'wall', k, 'z_wall', face, 'profile', profile, 'z_groove', z, 'w_groove', w, ...
    'r_groove', [r + groove, r], 'r_axial', axial, 'd_axial', bore, 'r_wall', axial, 'face', [], 'r_feed', D.R, 'r_root', NaN, 'd_drill', drill, ...
    'd_plate', drill, 'd_feed', drill, 'turn', 0, 'way', [D.R, z], 'side', 1, 'drain', drainOf(zB, face), 'liner', 0, 'inlet', [], 'ring', ring, 'kg', kg);
end

function q = drainOf(z0, z1)
% The holes through the lowest place of a sleeve that is free from z0 to the wall at z1.
MOST = 12;                                                 % their bore, mm (app assumption)
land = gbd.cad.oil.size('steel_land');
d = min(MOST, floor(z1 - z0 - 3 * land));
q = zeros(0, 2);
if d >= 4
    q = [z1 - 2 * land - d / 2, d];
end
end

function r = cavityAt(V, z0, z1)
% How far the inside of the housing is from the axis of the carrier between z0 and z1.
r = Inf;
for q = V.zones
    if q.z1 <= z0 + 1e-6 || q.z0 >= z1 - 1e-6
        continue
    end
    for a = (0:2:358) * pi / 180
        [~, in] = pathHit(q.cavity, [0 0], [cos(a), sin(a)]);
        r = min(r, norm(in));
    end
end
end

function [ok, kg] = stands(L, r, f_need, profile, ring)
% Whether a sleeve of the length L with the radii r = [inner, outer], held at one end, has its
% lowest natural frequency above f_need [Hz]: that of its bending, with E I and the mass per
% length, and that of its shear, (1/4L) sqrt(kappa G/rho) with kappa = 1/2 of a thin ring,
% taken together after Dunkerley. The ring of steel in one of aluminium sits near its free end. It
% counts as a mass at this end, which the same two stiffnesses hold, and as no stiffness.
% kg: the mass of the sleeve of this profile, with that ring.
[grade, class] = deal('4340', 'carb_steel');
if ~isempty(ring)
    [grade, class] = deal('6061', 'al6061');
end
g = gbd.cad.grade(grade);
rho = gbd.cad.material(class).rho * 1e9;                                 % kg/m³
kg = turnedVolume(turned(profile)) * rho * 1e-9;
[r, L] = deal(r * 1e-3, L * 1e-3);
[E, G] = deal(g.E_MPa * 1e6, g.E_MPa * 1e6 / (2 * (1 + g.nu)));
bending = 3.516 / (2 * pi * L^2) * sqrt(E * (r(2)^2 + r(1)^2) / 4 / rho);
shear = sqrt(G / 2 / rho) / (4 * L);
slow = 1 / bending^2 + 1 / shear^2;                                      % 1/f²
if ~isempty(ring)
    m = turnedVolume(turned(ring.profile)) * gbd.cad.material('carb_steel').rho;
    A = pi * (r(2)^2 - r(1)^2);
    slow = slow + (2 * pi)^2 * m * (L^3 / (3 * E * A * (r(2)^2 + r(1)^2) / 4) + 2 * L / (G * A));
    kg = kg + m;
end
ok = 1 / sqrt(slow) >= f_need;
end

function on = onAxis(V, k)
% The bearing seats of the wall k on the axis of the carrier.
on = arrayfun(@(s) s.wall == k && norm(s.xy) < 1e-6, V.bores);
end
