function Q = m2(L, in, sel)
%M2 The parts and places of an M2 design: two planetary stages on one axis.
%   Q = gbd.cad.plan.m2(L, in, sel) for gbd.cad.partPlan: L the design, in its inputs, sel
%   the selected bearings. Q is what gbd.cad.plan.finish takes.
%
%   Along z, in mm, as in the 3-D view (drawM2): the two carriers with carrier_side at both
%   ends of their zones, each ring in a wall of the housing; behind the second the coupling
%   that joins its carrier with the propeller shaft (gbd.cad.plan.coupling) and the wall with
%   the inner roller of that shaft. In front of that wall the housing is a nose: its length
%   gives the propeller shaft the span of its calculation. The first carrier floats: it
%   drives the second sun through the shaft 'inter', which reaches through its output plate,
%   so it is longer than the length of the design by that plate and its hub. The shaft of the
%   first sun comes in through a hole in the rear wall with running_clearance all round.
%   The first carrier: its hub on the intermediate shaft is as long as the spline there needs
%   (gbd.cad.plan.longerHub), or as its strength asks where it has to be thin to stay between the
%   planet pins (gbd.cad.plan.splineHub); the second stage moves forward by what is missing.
%   Parting plane: between the stages, where no shaft needs a wall. Each half takes its
%   stage from its open end.

[c, w, side] = deal(gbd.cad.rule('running_clearance'), gbd.cad.rule('housing_wall'), gbd.cad.rule('carrier_side'));
[t1, t2, s1, s2] = deal(L.t1, L.t2, L.s1, L.s2);
tc = gbd.cad.rule('carrier_plate_ratio') * [s1.b, s2.b];
zone1 = s1.b + 2 * tc(1) + 2 * side;
% the stages move apart until the hub of the first carrier is long enough for the splines
splineL = @(zone) zone - c - (side + tc(1) + s1.b + c);     % from the shaft's end to the hub's
T1 = in.K_over * in.T_PT * t1.i;
[longer, sized] = gbd.cad.plan.longerHub('carrier1', T1, L.inter.sh, in.shaft_sy, splineL(zone1));
zone1 = zone1 + longer;
hub1 = gbd.cad.plan.splineHub(T1, gbd.cad.plan.plainSpline(T1, L.inter.sh.d_o, L.inter.sh.d_i, in.shaft_sy), ...
    splineL(zone1), gbd.cad.plan.hubRoom(s1));
sized = [sized, gbd.cad.plan.hubSized('carrier1', L.inter.sh.d_o, splineL(zone1), hub1)];
zone1 = zone1 + hub1.L - splineL(zone1);
zP = [0, zone1] + side + tc;               % the planets
zB = zP + [s1.b, s2.b] + tc + gbd.cad.rule('planet_side_clearance');   % the outer faces of the carriers
K = gbd.cad.plan.coupling(L, in, zB(2) - tc(2), tc(2));
wall2 = K.from + w / 2;
bp = gbd.cad.plan.bearingRow('prop', L.prop.sh.d_o, sel, struct('span', in.prop_span, 'from', K.from));
[zones, rear] = gbd.cad.plan.zonesOf(bp, wall2 + w / 2);

massOf = @(k) struct('sun', L.mass.(['sun' k]), 'planets', L.mass.(['planets' k]), ...
    'ring', L.mass.(['ring' k]), 'carrier', L.mass.(['carrier' k]));
hub = struct('d', L.inter.sh.d_o, 'L', zone1 - c - zB(1), 'size', hub1, 'src', 'L.inter.sh.d_o', 'on', 'inter');
inter = struct('id', 'inter', 'sh', L.inter.sh, 'stations', ...
    [gbd.cad.plan.station(zP(1) + s1.b + c, zB(1) + hub.L, 'spline'), ...
    gbd.cad.plan.station(zP(2), zP(2) + s2.b, 'spline')], 'flange', [], 'xy', [0 0], 'src', 'L.inter.sh.', ...
    'mass', rgb_mass('shaft', in, L.inter.sh.d_o, L.inter.sh.d_i, L.inter.L));
hub2 = struct('d', L.prop.sh.d_o, 'L', K.hub_L, 'size', K.hub, 'src', 'L.prop.sh.d_o', 'on', K.part);
[stage2, on2, drive2, hold2] = gbd.cad.plan.planetaryParts(in, struct('t', t2, 's', s2, 'tag', '2', 'group', 2, ...
    'z', zP(2), 'D_h', L.env.D_h2, 'srcD', 'L.env.D_h2', 'srcT', 'L.t2.', 'srcS', 'L.s2.', ...
    'ringOn', 'housing_front', 'hub', hub2, 'drive', inter, 'mass', massOf('2')));
hub.on = drive2;
[quill, longer] = gbd.cad.plan.quill(L.quill, zP(1) + s1.b, s1.b, in);
[stage1, on1, ~, hold1] = gbd.cad.plan.planetaryParts(in, struct('t', t1, 's', s1, 'tag', '1', 'group', 1, ...
    'z', zP(1), 'D_h', L.env.D_h1, 'srcD', 'L.env.D_h1', 'srcT', 'L.t1.', 'srcS', 'L.s1.', ...
    'ringOn', 'housing_rear', 'hub', hub, 'drive', quill, ...
    'mass', massOf('1')));
prop = gbd.cad.plan.shaftPart('prop_shaft', gbd.cad.plan.propShaft(L, in, ...
    gbd.cad.plan.station(K.shaft(1), K.shaft(2), 'spline'), bp));

walls = [rear({}), ...
    gbd.cad.plan.wall('rear', 'ring', zP(1) + s1.b / 2, [0 0 L.env.D_h1 s1.b zP(1)], [], true, hold1), ...
    gbd.cad.plan.wall('front', 'ring', zP(2) + s2.b / 2, [0 0 L.env.D_h2 s2.b zP(2)], [], true, hold2), ...
    gbd.cad.plan.wall('front', 'inner', wall2, {[0 0], bp(1)}), ...
    gbd.cad.plan.wall('front', 'front', zones(end, 2), {[0 0], bp(2:3)})];
walls(1).passes = [0 0 L.quill.sh.d_o + 2 * c];
cast = struct('circles', [0 0 L.env.D_z], 'zones', zones, ...
    'joint', zone1, 'walls', walls, 'relief', [], 'mass', L.mass.housing, 'ribs', gbd.cad.plan.ribRule(zones), ...
    'bolt', in.joint_bolt);
Q.sized = [longer, sized, K.sized];
housing = gbd.cad.plan.housingParts(cast);

Q.parts = {stage1, stage2, gbd.cad.plan.splineParams(prop, K), gbd.cad.plan.couplingPart(K), housing, ...
    gbd.cad.plan.bearingParts('prop', bp, [0 0], L.prop.sh.d_o, 'L.prop.sh.d_o', in)};
Q.on = [on1; on2; {'prop_shaft', 'housing_front'; K.part, 'prop_shaft'; 'housing_front', 'housing_rear'; 'brg_prop', 'prop_shaft'}];
Q.cast = cast;
Q.walls = walls;
Q.joint = zone1;
Q.ends = [zones(1, 1), zones(end, 2)];
Q.axes = struct('name', 'output', 'xy', [0 0]);
Q.spans = gbd.cad.plan.span('prop_shaft', bp, in.prop_span);
Q.coupling = K;
Q.findings = [];
end
