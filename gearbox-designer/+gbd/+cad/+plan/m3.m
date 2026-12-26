function Q = m3(L, in, sel, lined)
%M3 The parts and places of an M3 design: two offset spur stages over two alike idlers.
%   Q = gbd.cad.plan.m3(L, in, sel, lined) for gbd.cad.partPlan: L the design, in its inputs, sel
%   the selected bearings, lined [true] for steel liners round the main bearings
%   (gbd.cad.plan.linerSeat). Q is what gbd.cad.plan.finish takes.
%
%   Axes: the output at [0 0], the input at [0 e], the idlers at [±y, e - a1 cos(alpha)] of
%   the design's offset L.g, the one at +y first. Each idler shaft is one part with its
%   pinion, 'idler_pinion', and carries the gear 'idler_gear'; both are one part with two
%   instances.
%   Along z, in mm, as in the 3-D view (drawM3): the first stage stage_side behind the rear
%   wall, the second where the idler shaft of the design puts it (L.idler.x), 20 mm further.
%   All bearings stand where the shaft calculations have them. The idlers have their rollers
%   in the rear wall and in the inner wall. The output gear sits midway between the rollers of
%   the propeller shaft: the inner one is in the rear wall, the outer one with the QJ in a
%   nose in front of the inner wall. It sits on crowned splines, on which the shaft can tilt
%   while the teeth of the two idlers keep the gear straight. The front roller of the input shaft stands beside the
%   output gear, whose tip its outer ring just clears (gbd.arch.m3.offset). A plate between the
%   stages carries it in a boss, from which the room for that gear is cut out. Its liner is as
%   thin as that gear asks for, and lies open on that side.
%   The plate is a part of its own. One with a half of the housing it would shut a stage in.
%   The rear half takes the first stage, the front half the second, each from its open end. The
%   holes in the plate let the idler pinions through.
%
%   Turns: the input pinion 0; each idler gear in mesh with it; the idler pinions as their
%   gears, the space of one over that of the other; the output gear in mesh with the first
%   idler pinion. The second idler is turned on by whole pitches of its gear until its
%   pinion meets the output gear too, which the offset of the design allows (the phasing
%   L.g.k of gbd.arch.m3.offset); finding idler_phase where it does not.

if nargin < 4
    lined = true;
end
[t, s1, s2, g] = deal(L.t, L.s1, L.s2, L.g);
[c, z1] = deal(gbd.cad.rule('running_clearance'), gbd.cad.rule('stage_side'));
[w, grow, th] = gbd.cad.plan.wallOf(in);
input = [0, g.e];
idlers = [g.y, g.e - s1.g.a * cos(g.alpha)];
idlers = [idlers; -idlers(1), idlers(2)];
zE = z1 + s1.b;                            % the last face of the first stage
zc = z1 + s1.b / 2;
x0 = zc - L.idler.x(1);                    % the rear end of the idler span of the design
z2 = x0 + L.idler.x(2) - s2.b / 2;         % the second stage
beside = g.e - s2.g.da2 / 2 - c;           % from the input axis to the output gear, with its clearance
alloy = gbd.cad.plan.linerMetal(in);
bi = gbd.cad.plan.bearingRow('pinion', L.inp.sh.d_o, sel, ...
    struct('ends', zc + [-1 1] * L.inp.L / 2, 'face', z1, 'lo', zE, 'hi', Inf, 'lined', lined, 'cast', alloy, 'beside', beside, 'load', in.axial.pinion));
bm = gbd.cad.plan.bearingRow('idler', L.idler.sh.d_o, sel, ...
    struct('ends', x0 + [0, L.idler.L], 'face', z1, 'lo', z2 + s2.b, 'hi', Inf, 'lined', lined, 'cast', alloy, 'closed', true, 'load', in.axial.idler));
bp = gbd.cad.plan.bearingRow('prop', L.prop.sh.d_o, sel, struct('span', in.prop_span, 'gear', z2 + [0 s2.b], ...
    'lined', lined, 'cast', alloy, 'load', in.axial.prop));
[bi, bm, bp] = gbd.cad.plan.holdsBeside(input, bi, idlers, bm, [0 0], bp);
step = bm(3).z + bm(3).B;                  % the front face of the inner wall
[zones, rear] = gbd.cad.plan.zonesOf(bp, step, th, true);

% ---- the turns
psi = atan2d(idlers(:, 2) - input(2), idlers(:, 1) - input(1));
phi2 = gbd.cad.plan.meshPhase(psi, t.z1, 0, t.z2, false);
toOut = atan2d(-idlers(:, 2), -idlers(:, 1));
phi4 = gbd.cad.plan.meshPhase(toOut(1), t.z3, phi2(1), t.z4, false);
turned = phi2(2) + (0:t.z2 - 1) * 360 / t.z2;
off = (gbd.cad.plan.meshPhase(toOut(2), t.z3, turned, t.z4, false) - phi4) * t.z4 / 360;
off = off - round(off);
[miss, k] = min(abs(off));
phi2(2) = turned(k);

% ---- the gears and their shafts
gearOf = @(z, s, mate) struct('z', z, 'mn', s.mn, 'alpha_n', in.alpha_n, 'b', s.b, 'mate', mate);
srcOf = @(z, s) struct('z', ['L.t.' z], 'mn', [s 'mn'], 'alpha_n', 'in.alpha_n', 'beta', [s 'g.beta'], ...
    'x', 'calc:gear_geometry', 'b', [s 'b']);
G = gearOf(t.z1, s1, 'idler_gear');
G.phase = 0;
[pinion, Q.sized] = gbd.cad.plan.pinionPart(G, struct('in', in, 'z', z1, 'xy', input, 'sh', L.inp.sh, 'bearings', bi, ...
    'src', srcOf('z1', 'L.s1.'), 'group', 1, 'rear', zones(1, 1), ...
    'mass', L.mass.pinion + rgb_mass('shaft', in, L.inp.sh.d_o, L.inp.sh.d_i, L.inp.L + 60)));

[idlerGear, thin] = disc('idler_gear', gearOf(t.z2, s1, 'pinion'), srcOf('z2', 'L.s1.'), s1, 1, L.idler.sh.d_o, ...
    'L.idler.sh.d_o', L.mass.idler_gears / 2, in);
idlerGear = gbd.cad.plan.place(idlerGear, [idlers, [z1; z1]], phi2);

G = gearOf(t.z3, s2, 'gear');
G.phase = phi2;
st = [gbd.cad.plan.station(bm), gbd.cad.plan.station(z1, zE, 'seat'), gbd.cad.plan.station(z2, z2 + s2.b, 'teeth')];
idlerPinion = gbd.cad.plan.shaftPart('idler_pinion', struct('sh', L.idler.sh, 'stations', st, 'flange', [], ...
    'xy', idlers, 'src', 'L.idler.sh.', 'mass', L.mass.idler_pinions / 2 ...
    + rgb_mass('shaft', in, L.idler.sh.d_o, L.idler.sh.d_i, L.idler.L + 60)), G, ...
    struct('group', 2, 'src', srcOf('z3', 'L.s2.')));

[gear, thin2] = disc('gear', gearOf(t.z4, s2, 'idler_pinion'), srcOf('z4', 'L.s2.'), s2, 2, L.prop.sh.d_o, ...
    'L.prop.sh.d_o', L.mass.gear, in);
gear = gbd.cad.plan.place(gear, [0 0 z2], phi4);

% ---- the housing
plate = (zE + z2) / 2;
joint = plate + [-1 1] * th.plate / 2;
through = gbd.cad.plan.ringD(L.prop.sh.d_o, [bp.D]) + 2 * c;    % the hole for the propeller shaft and its rings
ahead = through;
if lined && bp(2).seat.z0 < step
    if isempty(bp(2).seat.hold)
        ahead = bp(2).seat.D_out;          % its outer liner starts in the wall: no thin skin behind it
    else
        ahead = max(through, bp(2).seat.hold.step.D);      % the wall is part of the step that holds the liner
    end
end
walls = [rear({input, bi(1:2); idlers(1, :), bm(1:2); idlers(2, :), bm(1:2)}), ...
    gbd.cad.plan.wall('mid', 'stage', plate, {input, bi(3)}, [idlers, repmat(s2.g.da1 + 2 * c, 2, 1); 0 0 through]), ...
    gbd.cad.plan.wall('front', 'inner', step - th.front / 2, {idlers(1, :), bm(3); idlers(2, :), bm(3)}, [0 0 ahead]), ...
    gbd.cad.plan.wall('front', 'front', zones(end, 2), {[0 0], bp(2:3)})];
relief = [0, 0, s2.g.da2 + 2 * c, z2 - c, max(bi(3).z + bi(3).B, z2)];
if lined && g.e - relief(3) / 2 - bi(3).seat.D_out / 2 < gbd.cad.rule('liner_t_min')
    relief(3) = 2 * (g.e - bi(3).seat.D_out / 2 + 1);      % no thin edge of aluminium beside the liner
end
D = max(s1.g.da2, s2.g.da1) + L.env.D_z - max([s2.g.da2, 2 * g.y + s1.g.da2, 2 * g.y + s2.g.da1]);
cast = struct('circles', [0 0 L.env.D_z; input, L.env.D_z; idlers, [D; D]] + [0 0 grow], ...
    'zones', zones, 'joint', joint, 'walls', walls, 'relief', relief, 'mass', L.mass.housing, 'ribs', gbd.cad.plan.ribRule(zones, in), ...
    'wall', w, 'thick', th, 'bolt', in.joint_bolt);

prop = gbd.cad.plan.shaftPart('prop_shaft', ...
    gbd.cad.plan.propShaft(L, in, [gbd.cad.plan.station(bp(1)), gbd.cad.plan.station(z2, z2 + s2.b, 'spline')], bp(2:3)));
K = gbd.cad.plan.crownedSpline(L.prop.sh.d_o, L.prop.sh.d_i, in.T_prop, in.K_over);
K = gbd.cad.plan.crowned(K, max(K.L, s2.b));
[K.type, K.part, K.z_shaft] = deal('gear', 'gear', z2 + s2.b / 2);

Q.parts = {pinion, idlerGear, idlerPinion, gear, gbd.cad.plan.splineParams(prop, K), 'housing', ...
    gbd.cad.plan.bearingParts('pinion', bi, input, L.inp.sh.d_o, 'L.inp.sh.d_o', in), ...
    gbd.cad.plan.bearingParts('idler', bm, idlers, L.idler.sh.d_o, 'L.idler.sh.d_o', in), ...
    gbd.cad.plan.bearingParts('prop', bp, [0 0], L.prop.sh.d_o, 'L.prop.sh.d_o', in)};
Q.on = {'pinion', 'housing_rear'; 'idler_gear', 'idler_pinion'; 'idler_pinion', 'housing_rear'; ...
    'gear', 'prop_shaft'; 'prop_shaft', 'housing_front'; 'housing_mid', 'housing_rear'; 'housing_front', 'housing_mid'; ...
    'brg_pinion', 'pinion'; 'brg_idler', 'idler_pinion'; 'brg_prop', 'prop_shaft'};
Q.cast = cast;
Q.walls = walls;
Q.joint = joint;
Q.ends = [zones(1, 1), zones(end, 2)];
Q.axes = struct('name', {'output', 'input', 'idler_1', 'idler_2'}, ...
    'xy', {[0 0], input, idlers(1, :), idlers(2, :)});
Q.spans = [gbd.cad.plan.span('pinion', bi, L.inp.L), gbd.cad.plan.span('idler_pinion', bm, L.idler.L), ...
    gbd.cad.plan.span('prop_shaft', bp, in.prop_span)];
Q.coupling = K;
Q.findings = [thin, thin2, gbd.cad.plan.overhung(prop, z2 + s2.b / 2, bp)];
if miss > 1e-3
    Q.findings(end + 1) = gbd.cad.plan.finding('idler_phase', miss);
end
end

function [p, thin] = disc(id, G, src, s, group, d_o, srcBore, mass, in)
% A gear on its shaft of the diameter d_o, and the finding thin_rim, [] where its rim will do.
src.bore = srcBore;
src.hub_len = src.b;
p = gbd.cad.part.gear(id, G, struct('bore', d_o, 'chamfer', gbd.cad.rule('shoulder_fillet'), 'web', gbd.cad.plan.webOf(in)), ...
    struct('group', group, 'src', src));
p.mass_model_kg = mass;
[cut, thin] = gbd.cad.plan.rimOf({p.name_tr, p.name_en}, G.z * s.g.mt, G.mn, d_o);
if ~cut
    thin = thin([]);
end
end
