function H = helicopter(f_T, K)
%HELICOPTER The planetary stage of the UH-60A main gearbox against its measured temperatures.
%   H = gbd.therm.helicopter(f_T) builds the stage with the rules of the app (gbd.therm.gearBody,
%   gbd.therm.assemble) at the share f_T of its full torque, 100 % speed. H has the fields
%     names      {'sun gear', 'ring gear', 'planet bearing, inner ring'}
%     measured   their temperatures as read from the figures [°C]
%     mid, lo, hi   those of the network: middle coefficients, and the range (gbd.therm.corner)
%     balance    the balance of the middle solution
%   H = gbd.therm.helicopter(f_T, K) only solves the stage for the coefficients K: H.r is the output
%   of gbd.therm.solve.
%
%   What is known, by source:
%     NASA TP-2911 (Coe, 1989): the heats of Table VII (0.25 % of the power through each
%       mesh, half to each gear), the oil flows of Table VI [W/K], inlet 355 K and air 300 K,
%       the planet bearing of Table II (18 rollers of 19.5 x 29.5 mm on 140 mm, bore 110,
%       outer diameter 170) and its speed of 709 rpm on the pin; the measured temperatures of
%       Figs. 10(a) and 12(a), (b), read from the drawing to about 0.5 K. The bearing: mean of
%       three thermocouples; the ring: mean of two
%     NASA TP-2698 (Oswald, 1987), Table II: teeth 62, 83 and 228, module 2.87, pressure angle
%       22.5 deg, face widths 81.5 (sun) and 60.5 (ring), sun torque 14 000 N m
%   What is not: the planets are taken as wide as the ring, the rims of sun and ring three
%   modules thick (the rule of the app's gears), the heat of the planet bearings from
%   gbd.calc.efficiency.bearingLoss with the factors of the app, the carrier as two faces of
%   540 mm (the planets' outer reach). Shafts and housing are left out: the stage gives its
%   heat to its oil only. The real ring also gives heat to the case that holds it. The report
%   prints neither the size of its flange nor the temperature of the lower case, so this path
%   cannot be built without a guess.

C0 = 273.15;
torque = [0.10, 0.25, 0.50, 0.75, 1.00];
sun = [190.3, 198.6, 203.4, 209.7, 216.0];                             % °F, Fig. 12(a)
ring = mean([192, 196, 200.4, 205, 211.9; 193.4, 197.2, 202.2, 207.6, 213.7]);          % 12(b)
bearing = mean([187.6, 192.7, 198.3, 206.1, 214.1; 181.9, 187.8, 191.9, 199.4, 207.2; ...
    184.8, 189.8, 194.9, 203.0, 210.5]);                                                % 10(a)
H = struct('names', {{'sun gear', 'ring gear', 'planet bearing, inner ring'}}, ...
    'measured', ([interp1(torque, sun, f_T), interp1(torque, ring, f_T), interp1(torque, bearing, f_T)] - 32) * 5 / 9);

[m, N, b] = deal(2.87, 5, 60.5);
steel = gbd.therm.material('carb_steel');
k = steel.k;
B = struct('case', struct('name', {}, 'A_in', {}, 'A_out', {}, 'C', {}), 'boss', struct('id', {}, 'A_in', {}, 'A_out', {}, 'C', {}), ...
    'join', [], 'shaft', [], 'bearing', [], 'flange', 0);
B.gear = [gearOf('sun', 62, 81.5, m, k, 1), gearOf('planet', 83, b, m, k, N, 85), gearOf('ring', 228, b, m, k, 1)];
F_t = 2000 * 14000 / 177.8 / N;                                        % of one planet at full torque [N]
touch = @(r1, r2, eps) struct('count', N, 'b', b, 'eps', eps, 'rho', sind(22.5) / (1 / r1 + 1 / r2), ...
    'F', F_t / cosd(22.5), 'v', (1207 - 258) * 2 * pi / 60 * 0.0889 * sind(22.5), ...
    'k', k, 'alpha', k / (steel.rho * steel.cp));
eps = @(z, x) contactRatio(z, x, 22.5);
B.mesh = struct('loss', {'sp', 'pr'}, 'gears', {[1 2], [2 3]}, 'stage', 'planet', ...
    'touch', {touch(62 * m / 2, 83 * m / 2, eps(62, 83)), touch(83 * m / 2, -228 * m / 2, eps(83, -228))});
B.planet = struct('tag', '', 'loss', 'planet', 'plain', false, 'pin', 'planet_pin', 'carrier', 'carrier', ...
    'rollers', 'planet_rollers', 'thrown', 'thrown', 'C', [0 0 0], ...
    'A', N * pi * 29.5 * [140 - 19.5, 18 * 19.5, 140 + 19.5], 'A_pin', N * pi * 110 * b, ...
    'A_carrier', pi / 2 * (540^2 - 180^2), 'R_carrier', 0, 'hub', 0, 'seat', '', ...
    'touch', struct('count', N, 'type', 'planet', 'Z', 18, 'D_w', 19.5, 'L', 29.5, 'd_m', 140, 'n', 709, ...
        'F_t', 2 * F_t, 'F_0', 0, 'k', k, 'alpha', k / (steel.rho * steel.cp)));

oil = gbd.calc.shared.oil('mil23699', 90);
[f0, f1] = gbd.calc.efficiency.planetFactors(29.5, 19.5, 110);
r = gbd.calc.efficiency.bearingLoss(140, 709, oil.nu, 2 * F_t * f_T, f0, f1);           % both meshes load it
w = 709 * 2 * pi / 60 / 1000;
items = struct('kind', {'mesh', 'mesh', 'bearing'}, 'part', {'sp', 'pr', 'planet'}, ...
    'P', {2 * 2242 * f_T, 2 * 2242 * f_T, N * r.P}, 'P0', {0, 0, N * r.M0 * w});
% the oil of the sun has passed a mast bearing and the lower bearing of the sun's shaft, that of
% the planet bearings the bevel gear and the upper bearing
op = struct('f_T', f_T, 'T_feed', 355 - C0, 'T_air', 300 - C0, 'mcp', struct('sp', 30.8 + 2 * 61.6, 'planet', 1046.4));
op.feed = struct('sp', op.T_feed + (37 + 403) * f_T / op.mcp.sp, ...
    'planet', op.T_feed + (3032 + 201) * f_T / op.mcp.planet);
build = @(K) gbd.therm.assemble(B, items, op, K);
if nargin > 1
    H.r = gbd.therm.solve(build(K));
    return
end
ids = {'sun.body', 'ring.body', 'planet_pin'};
c = gbd.therm.corner(build, {'jet_flank', 'jet_catch', 'mesh_film', 'roller_film', 'bearing_oil', 'bearing_catch', ...
    'thrown_oil', 'seat'}, ...
    @(r) cellfun(@(id) r.T(strcmp(r.id, id)), ids));
[H.mid, H.lo, H.hi, H.corner] = deal(c.mid, c.lo, c.hi, c);
H.balance = gbd.therm.solve(build(c.K_mid)).balance;
end

function g = gearOf(id, z, b, m, k, count, r_in)
% A gear of the stage; its rim three modules thick when its other radius is not given.
s = 1 - 2 * strcmp(id, 'ring');
r = z * m / 2;
rf = r - s * 1.25 * m;
if nargin < 7
    r_in = rf - s * 3 * m;
end
h = gbd.therm.gearBody(struct('z', z, 'b', b, 'r', r, 'ra', r + s * m, 'rf', rf, 'beta', 0, 'alpha_n', 22.5, ...
    'widths', [sort([rf, r_in]), b], 'k', k, 'count', count));
g = struct('id', id, 'role', id, 'teeth', [id '.teeth'], 'body', [id '.body'], 'cut', false, 'C_teeth', 0, ...
    'C_body', 0, 'A_flank', h.A_flank, 'A_side', h.A_side, 'A_bore', h.A_bore, 'R_teeth', h.R_teeth, ...
    'R_bore', h.R_bore, 'seat', '');
end

function e = contactRatio(z1, z2, alpha)
% The transverse contact ratio of a spur pair with full addenda; z2 below zero for a ring.
part = @(z) abs(z) * (sqrt(((z + 2) / z)^2 - cosd(alpha)^2) - sind(alpha)) / 2;
e = (part(z1) + sign(z2) * part(z2)) / (pi * cosd(alpha));
end
