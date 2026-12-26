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
%   Fields of S:
%     type, wall (row of V.walls), z_wall the face it sits on: that of the wall or the end of the
%                 liner
%     profile     rows [r z] of its section, z_groove, w_groove, r_groove [bottom, open side]
%     r_axial, d_axial   the drilling along the axis that leads from the wall to the groove
%     r_wall      radius of the drilling in the wall, larger than r_axial only with face
%     face        [r_in r_out depth] of the groove in the face of the foot, [] without one
%     r_feed      radius at which the oil enters the carrier
%     d_drill     bore of the drillings from the groove to the plate
%     d_plate     bore of those that run outwards in the plate: there is more metal round them
%                 than in a thin hub
%     way         rows [r z]: the way in the carrier from the groove to its plate; the last z
%                 is the plane of the plate in which the drillings run outwards
%     side        1 when the wall lies ahead of the carrier, -1 behind it
%     drain       rows [z d]: the holes through the lowest place of the sleeve, through which the
%                 oil of the bearing in the wall leaves the room inside it; empty without room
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
    S = roundHub(D, V, bore, c, f_need);
end
if isempty(S)
    S = roundRim(D, V, bore, c, f_need);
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
        'r_feed', D.r_bore, 'd_drill', drill, 'd_plate', drill, 'way', [D.r_bore, z], 'side', -1, 'drain', drain, ...
        'liner', on, 'inlet', inlet);
    return
end
end

function S = roundHub(D, V, bore, c, f_need)
% The sleeve round the hub of plate B, [] without room.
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
w = min(w, drill + 1);
z = (first + last) / 2;
r = D.r_hub + gap;
beside = V.turning(:, 3) < face & V.turning(:, 4) > zB + D.hub_L + 1e-6 & hypot(V.turning(:, 1), V.turning(:, 2)) < 1e-6;
foot = max([open_ + 1; r; V.turning(beside, 5) + c]);      % clear of what turns between hub and wall
bore = max(bore, ceil((face - first) / size_('drill_ratio') / 0.5 - 1e-9) * 0.5);      % drilled along its whole length
axial = max([r + groove + land + bore / 2, open_ + V.w + bore / 2, foot + land + bore / 2]);
out = axial + bore / 2 + land + 4;
if ~stands(face - first, [foot, out], f_need)
    return
end
profile = [r first; out first; out face; foot face];
if foot > r + 1e-6
    profile = [profile; foot last; r last];
end
profile = [profile; r, z + w / 2; r + groove, z + w / 2; r + groove, z - w / 2; r, z - w / 2];
S = struct('type', 'hub', 'wall', k, 'z_wall', face, 'profile', profile, 'z_groove', z, 'w_groove', w, ...
    'r_groove', [r + groove, r], 'r_axial', axial, 'd_axial', bore, 'r_wall', axial, 'face', [], 'r_feed', D.r_hub, 'd_drill', drill, 'd_plate', plate, ...
    'way', [D.r_hub, z; (root + inner) / 2, z; (root + inner) / 2, zB - D.tc / 2], 'side', 1, 'drain', drainOf(last, face), 'liner', 0, 'inlet', []);
end

function S = roundRim(D, V, bore, c, f_need)
% The sleeve round the rim of plate B, [] without room. A ring gear beside the carrier may leave
% only a part of the rim free.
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
r = D.R + gap;
bore = max(bore, ceil((face - first) / size_('drill_ratio') / 0.5 - 1e-9) * 0.5);      % drilled along its whole length
axial = r + groove + land + bore / 2;
out = axial + bore / 2 + land;
turns = V.turning(:, 3) < face & V.turning(:, 4) > first - c;
near = hypot(V.turning(:, 1), V.turning(:, 2));
central = turns & near < 1e-6 & V.turning(:, 4) > zB + 1e-6;
if any(V.turning(central, 5) + c > r) || any(near(turns & near > 1e-6) - V.turning(turns & near > 1e-6, 5) < out + c) ...
        || r < V.walls(k).open + 1 || out + c > cavityAt(V, first, face) || ~stands(face - first, [r, out], f_need)
    return
end
profile = [r first; out first; out face; r face; r, z + w / 2; r + groove, z + w / 2; r + groove, z - w / 2; r, z - w / 2];
S = struct('type', 'rim', 'wall', k, 'z_wall', face, 'profile', profile, 'z_groove', z, 'w_groove', w, ...
    'r_groove', [r + groove, r], 'r_axial', axial, 'd_axial', bore, 'r_wall', axial, 'face', [], 'r_feed', D.R, 'd_drill', drill, ...
    'd_plate', drill, 'way', [D.R, z], 'side', 1, 'drain', drainOf(zB, face), 'liner', 0, 'inlet', []);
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

function ok = stands(L, r, f_need)
% Whether a sleeve of the length L with the radii r = [inner, outer], held at one end, has its
% lowest natural frequency above f_need [Hz]: that of its bending, with E I and the mass per
% length, and that of its shear, (1/4L) sqrt(kappa G/rho) with kappa = 1/2 of a thin ring,
% taken together after Dunkerley.
g = gbd.cad.grade('4340');
rho = gbd.cad.material('carb_steel').rho * 1e9;                          % kg/m³
[r, L] = deal(r * 1e-3, L * 1e-3);
bending = 3.516 / (2 * pi * L^2) * sqrt(g.E_MPa * 1e6 * (r(2)^2 + r(1)^2) / 4 / rho);
shear = sqrt(g.E_MPa * 1e6 / (2 * (1 + g.nu)) / 2 / rho) / (4 * L);
ok = 1 / sqrt(1 / bending^2 + 1 / shear^2) >= f_need;
end

function on = onAxis(V, k)
% The bearing seats of the wall k on the axis of the carrier.
on = arrayfun(@(s) s.wall == k && norm(s.xy) < 1e-6, V.bores);
end
