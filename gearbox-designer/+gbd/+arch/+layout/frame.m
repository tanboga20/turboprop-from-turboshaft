function H = frame(kind, q, P, in, r)
%FRAME The shafts, bearings and the lengths of the housing of designs, as they are drawn.
%   H = gbd.arch.layout.frame(kind, q, P, in, r): kind 'M0' to 'M4'; q has the fields b1 and b2,
%   the face widths of the stages, d_in and d_mid, the diameters of the input shaft and of the
%   intermediate or idler shafts, D_z and a, the diameter and the axis offset of the outline,
%   for M2 and M4 also L_in, the length of the input shaft, for M3 L_mid, the span of an idler
%   shaft, and da1, the tip circle of its pinion [mm]: numbers, or arrays that expand against
%   each other. Optional are di_in and di_mid, the bores of these shafts (in.shaft_bore times the
%   diameter where left out), room, the largest hub between the pins of the last stage (Inf),
%   beside, what the output gear of M3 leaves the liner of the input shaft (Inf), and the axial
%   forces F_in and F_mid of these shafts at limit load [N], one number each (0). P is
%   gbd.arch.layout.propEnd of the propeller shaft, in the inputs of the calculation, r
%   gbd.arch.layout.drawnRules.
%   The parts stand where the drawings put them (gbd.cad.partPlan). H has the fields
%     prop, own, bearings, coupling   the volumes of the propeller shaft, of the other shafts
%                (without the teeth cut on them), both with the rings between what they carry, of
%                all bearings and of the coupling [mm^3]
%     long       the lengths of these shafts, prop, in and mid [mm]: a bore takes pi/4 of its square times
%                this off the volume (both mid shafts of M3 together)
%     lining, screws, cast   the liners of the bearings with the rings that hold them, the screws
%                of these rings, and what the housing gets for both (gbd.arch.layout.lined, .pushed)
%     L_hub, D_hub   the length and the diameter of the hub of the last carrier; in M2 L_hub is
%                {1x2}, for both carriers
%     D_z, a, step, D_nose, L_nose, L_rear   the housing: outline, length to its front wall, the
%                diameter of the nose and its lengths before and behind the housing
%     seats      a cell with the rows {D, length, place} of the seats of the liners, place 0 in a wall,
%                1 in the middle plate, 2 in a nose
%     passes, plate, plate_passes, walls   cells with the diameters of openings in the walls and
%                in the middle plate, whether there is one, and the walls that hold a ring gear
%     joint      the place of the parting plane
%     z_prop, S, M   the places of the bearings of the propeller shaft, of the input shaft and of
%                the others: rear roller, ball bearing and front roller (S and M only where
%                a shaft has bearings of its own)
%   gbd.arch.layout.housingVolume makes the housing of H, gbd.arch.layout.drawnMass weighs all.

[z1, c, side, play] = deal(r.stage_side, r.running_clearance, r.carrier_side, r.planet_side_clearance);
given = struct('di_in', [], 'di_mid', [], 'room', Inf, 'beside', Inf, 'F_in', 0, 'F_mid', 0);
for f = {'F_in', 'F_mid', 'beside', 'di_in', 'di_mid', 'room'}
    if ~isfield(q, f{1})
        q.(f{1}) = given.(f{1});
    end
end
if isempty(q.di_in)
    q.di_in = in.shaft_bore * q.d_in;
end
if isempty(q.di_mid) && isfield(q, 'd_mid')
    q.di_mid = in.shaft_bore * q.d_mid;
end
H = struct('D_z', q.D_z, 'a', q.a, 'step', 0, 'D_nose', P.D_nose, 'L_nose', 0, 'L_rear', 0, 'L_hub', 0, 'D_hub', NaN, ...
    'seats', {{}}, 'passes', {{}}, 'plate', false, 'plate_passes', {{}}, 'walls', 0, 'prop', 0, 'own', 0, ...
    'bearings', P.bearings, 'coupling', 0, 'lining', P.ring, 'screws', P.screws, 'cast', P.cast, 'joint', NaN, ...
    'D_pad', P.D_pad, 'L_pad', P.L_pad, ...
    'z_prop', {{}}, 'S', [], 'M', []);
span = q.b1 + in.span1_extra;
switch kind
    case 'M0'                                  % the pinion shaft beside the propeller shaft
        S = gearShaft(q.d_in, z1 + q.b1 / 2 - span / 2, z1 + q.b1 / 2 + span / 2, z1, z1 + q.b1, Inf, q.F_in, r);
        H.step = S.z_end;
        [H, lo, through] = propRow(H, z1, q.b1, in, P, r);
        H.joint = H.step - r.housing_wall - r.housing_flange_t;
        H.long.in = r.input_end + S.z_end - min(lo, 0);
        H.own = 2 * S.collar + S.liner.ring + shaft(q.d_in, q.di_in, H.long.in);
        H.bearings = H.bearings + 3 * S.bearing;
        H = lining(H, S, 1, S.liner.closed, r);
        H.seats = [H.seats; {S.liner.D_o, S.liner.L_pair, 0; S.liner.D_one, S.liner.L_one, 0}];
        H.passes = {through};
        H.S = S;
    case 'M1'                                  % the mid shaft carries the gear and the sun
        tc = gbd.arch.layout.plateOf(q.b2, in, r);
        zP = q.b1 + 2 * z1 + side + tc;        % the planets
        hi = zP - play - tc;                   % the rear plate of the carrier
        ends = {z1 + q.b1 / 2 - span / 2, z1 + q.b1 / 2 + span / 2};
        S = gearShaft(q.d_in, ends{:}, z1, z1 + q.b1, hi, q.F_in, r);
        M = gearShaft(q.d_mid, ends{:}, z1, z1 + q.b1, hi, q.F_mid, r);
        H = coupled(H, zP + q.b2 + play, tc, q.room, in, P, r);
        [H.long.in, H.long.mid] = deal(r.input_end + S.z_end, zP + q.b2 - M.z_qj);
        H.own = 2 * S.collar + S.liner.ring + shaft(q.d_in, q.di_in, H.long.in) ...
            + M.collar + M.liner.ring + shaft(q.d_mid, q.di_mid, H.long.mid);
        H.bearings = H.bearings + 3 * S.bearing + 3 * M.bearing;
        for X = [S, M]
            [V, L] = single(X, z1 + q.b1, hi, r);
            H = lining(H, X, 1, V, r);
            H.seats = [H.seats; {X.liner.D_o, X.liner.L_pair, 0; X.liner.D_one, L, 1}];
        end
        [H.plate, H.walls, H.S, H.M] = deal(true, 1, S, M);
        H.joint = ends{2} - r.housing_plate_t / 2;
    case 'M2'                                  % two planetary stages, joined by the mid shaft
        [tc1, tc2] = deal(gbd.arch.layout.plateOf(q.b1, in, r), gbd.arch.layout.plateOf(q.b2, in, r));
        zone1 = q.b1 + 2 * tc1 + 2 * side;
        H = coupled(H, zone1 + side + tc2 + q.b2 + play, tc2, q.room, in, P, r);
        H.L_hub = {side - c - play, H.L_hub};
        [H.long.in, H.long.mid] = deal(q.L_in, zone1 + tc2 + q.b2 - tc1 - q.b1 - c);
        H.own = shaft(q.d_in, q.di_in, H.long.in) + shaft(q.d_mid, q.di_mid, H.long.mid);
        H.passes = {q.d_in + 2 * c};
        H.walls = 2;
        H.joint = zone1;
    case 'M3'                                  % two parallel stages over two idler shafts
        x0 = z1 - in.span1_extra / 2;
        z2 = x0 + q.L_mid - in.span1_extra / 2 - q.b2;
        S = gearShaft(q.d_in, x0, x0 + span, z1, z1 + q.b1, Inf, q.F_in, r, q.beside);
        M = gearShaft(q.d_mid, x0, x0 + q.L_mid, z1, z2 + q.b2, Inf, q.F_mid, r);
        H.step = M.z_end;
        [H, lo, through] = propRow(H, z2, q.b2, in, P, r);
        [H.long.in, H.long.mid] = deal(r.input_end + S.z_end - min(lo, 0), 2 * (M.z_end - M.z_qj));
        H.own = 2 * S.collar + S.liner.ring + shaft(q.d_in, q.di_in, H.long.in) ...
            + 2 * (M.collar + M.liner.ring + shaft(q.d_mid, q.di_mid, H.long.mid / 2) ...
            + sleeve(q.d_mid, M.D, z1 - M.z_rear - M.B, r) + sleeve(q.d_mid, M.D, z2 - z1 - q.b1, r));
        H.bearings = H.bearings + 3 * S.bearing + 6 * M.bearing;
        [V, L] = single(S, z1 + q.b1, Inf, r);
        H = lining(lining(H, S, 1, V, r), M, 2, M.liner.closed, r);
        H.seats = [H.seats; {S.liner.D_o, S.liner.L_pair, 0; S.liner.D_one, L, 1}; ...
            repmat({M.liner.D_o, M.liner.L_pair, 0; M.liner.D_one, M.liner.L_one, 0}, 2, 1)];
        H.passes = {through};
        H.plate_passes = {P.d + r.shoulder_ratio * (P.D - P.d) + 2 * c, q.da1 + 2 * c, q.da1 + 2 * c};
        [H.plate, H.S, H.M, H.z2] = deal(true, S, M, z2);
        H.joint = (z1 + q.b1 + z2 - r.housing_plate_t) / 2;
    case 'M4'                                  % one planetary stage
        tc = gbd.arch.layout.plateOf(q.b1, in, r);
        H = coupled(H, side + tc + q.b1 + play, tc, q.room, in, P, r);
        H.joint = H.step - r.housing_wall - r.housing_flange_t;
        H.long.in = q.L_in;
        H.own = shaft(q.d_in, q.di_in, H.long.in);
        H.passes = {q.d_in + 2 * c};
        H.walls = 1;
    otherwise
        error('gbd:arch:drawnMass', 'Unknown arrangement: %s.', char(kind));
end
end

function V = shaft(d, d_i, L)
% A tube.
V = pi / 4 * (d.^2 - d_i.^2) .* L;
end

function V = sleeve(d, D, gap, r)
% The ring that fills a gap between what a shaft carries (gbd.cad.plan.spacers): a long one is
% thin between its ends.
high = r.shoulder_ratio * (D - d) / 2;
ring = @(h) pi * ((d / 2 + h).^2 - (d / 2).^2);
thin = high > r.spacer_wall + 1 & gap > 2 * high + 5;
V = (gap >= r.spacer_least) .* (~thin .* ring(high) .* gap ...
    + thin .* (2 * ring(high) .* high + ring(r.spacer_wall) .* (gap - 2 * high)));
end

function S = gearShaft(d, z_a, z_b, z, zEnd, hi, F_a, r, room)
% A shaft with a gear from z to zEnd between its bearings, whose span is z_a to z_b: the places
% of the bearings (gbd.cad.plan.bearingRow), their steel, the shoulder and the liners.
c = r.running_clearance;
S.D = r.bearing_D_slope * d + r.bearing_D_offset;
S.B = r.bearing_B_ratio * S.D;
S.bearing = r.bearing_fill * pi / 4 * (S.D.^2 - d.^2) .* S.B;
if nargin < 9
    room = Inf;
end
S.liner = gbd.arch.layout.lined(d, S.D, S.B, S.B, r, room);
S.held = gbd.arch.layout.pushed(d, S.D, S.liner.D_o, -1, struct('P', F_a, 'M', Inf, 'way', -1), r);
S.z_rear = min(z_a - S.B / 2, z - c - S.held.t - S.B);
S.z_qj = S.z_rear - S.liner.two - S.B;
S.z_end = max(min(z_b - S.B / 2, hi - c - S.B), zEnd + c) + S.B;
h = r.shoulder_ratio * (S.D - d) / 2;
S.collar = pi / 4 * ((d + 2 * h).^2 - d.^2) .* h;
end

function [V, L] = single(S, zEnd, hi, r)
% The liner of the front roller: with a shoulder towards the gear, or on the other side, where
% there is room for one.
[c, one] = deal(r.running_clearance, S.liner.one);
there = S.z_end - S.B - one >= zEnd + c - 1e-9 | S.z_end + one <= hi - c + 1e-9;
V = there .* S.liner.open + ~there .* S.liner.plain;
L = there .* S.liner.L_one + ~there .* S.B;
end

function H = lining(H, S, n, one, r)
% n shafts S with their liners, one the volume of that of the single roller.
q = S.held;
H.lining = H.lining + n * (S.liner.pair + one + q.ring);
H.screws = H.screws + n * q.screws;
if q.t > 0
    in_wall = max(min(S.z_qj + q.L_pad, r.housing_wall) - max(S.z_qj, 0), 0);
    H.cast = H.cast + n * (q.step - q.taps ...
        + pi / 4 * max(q.D_pad^2 - (S.liner.D_o + 2 * r.housing_wall)^2, 0) * (q.L_pad - in_wall));
end
end

function H = coupled(H, z0, tc, room, in, P, r)
% The coupling that starts at z0, on the hub of a carrier with plates of the thickness tc, and
% the propeller shaft in the nose before it.
c = r.running_clearance;
[H.D_hub, K, mouth] = gbd.arch.layout.hubOf(P, max(P.K, tc + r.coupling_hub_min), room);
H.L_hub = K - tc;
t = (max(r.coupling_outer_ratio * P.d, mouth) - P.d) / 2;  % the wall of its mouth
arm = K + 2 * c + t;
[ri, ro, R] = deal(P.d_i / 2, P.d / 2, P.d / 2 + t);
H.coupling = pi * ((ro.^2 - ri.^2) .* (K + c) + (R.^2 - ri.^2) .* t + (R.^2 - ro.^2) .* (K + c));
from = z0 + arm + K + c;                       % the inner wall and the first bearing
q = P.lined{1};
last = max(from + P.B / 2 + in.prop_span - P.B / 2, from + P.B + q.one + c * (P.step > 0) + P.step + P.B_qj + q.two);
H.step = from + r.housing_wall;
H.L_nose = last + P.B - H.step;
H.z_prop = {from + P.B / 2, last - q.two - P.B_qj / 2, last + P.B / 2};
H.long.prop = last + P.B + P.gap + P.t - z0 - arm;
H.prop = P.flange + P.collar + shaft(P.d, P.d_i, H.long.prop) ...
    + q.ring + sleeve(P.d, P.D, last - q.two - P.B_qj - from - P.B, r);
H.lining = H.lining + q.pair + q.open;
H.seats = {q.D_one, q.L_one, 2; q.D_o, q.L_pair, 2};
end

function x = spread(x, at, shape)
x = reshape(x(at), shape);
end

function [H, lo, through] = propRow(H, z, b, in, P, r)
% The propeller shaft with a gear on it from z to z + b, its bearings on both sides, and the hole
% for it in the wall before the gear.
c = r.running_clearance;
middle = z + b / 2;
d = P.d;
d(isnan(d)) = 0;
[~, first, at] = unique(d);                    % thousands of shafts at once in a search, of a few diameters
lined = [P.lined{first}];
own = @(name) spread([lined.(name)], at, size(P.d));
if isscalar(P.d)
    own = @(name) lined.(name);                % one shaft, thousands of times
end
[one, two] = deal(r.liner_drill + 2 * r.liner_land + c, r.liner_drill + 2 * r.liner_land + 2 * c);
lo = min(middle - (in.prop_span + P.B) / 2, z - c - P.B);
out = max(middle + (in.prop_span - P.B) / 2, z + b + c + P.step + P.B_qj + two);
open = lo + P.B + one <= z - c + 1e-9;         % the gear leaves the liner room for its shoulder
L_in = open .* own('L_one') + ~open .* P.B;
H.L_nose = max(out + P.B - H.step, 0);
H.z_prop = {lo + P.B / 2, out - two - P.B_qj / 2, out + P.B / 2};
H.L_rear = max(-lo, 0) .* (lo + L_in <= 0);    % a nose behind the housing holds the bearing
H.long.prop = out + P.B + P.gap + P.t - lo;
H.prop = P.flange + P.collar + shaft(P.d, P.d_i, H.long.prop) + own('ring') ...
    + sleeve(P.d, P.D, z - lo - P.B, r) + sleeve(P.d, P.D, out - two - P.B_qj - z - b, r);
H.lining = H.lining + own('pair') + open .* own('open') + ~open .* own('plain');
H.seats = {own('D_one'), L_in, 2 * (H.L_rear > 0); own('D_o'), own('L_pair'), 2};
inside = out - two - P.B_qj < H.step;          % the liner starts in this wall
through = inside .* own('D_o') + ~inside .* (P.d + r.shoulder_ratio * (P.D - P.d) + 2 * c);
end
