function Q = m1(L, in, sel)
%M1 The parts and places of an M1 design: an offset parallel stage and a planetary stage.
%   Q = gbd.cad.plan.m1(L, in, sel) for gbd.cad.partPlan: L the design, in its inputs, sel
%   the selected bearings. Q is what gbd.cad.plan.finish takes.
%
%   Along z, in mm, as in the 3-D view (drawM1): the first stage stage_side behind the rear
%   wall; between the stages a plate with the front rollers of the input and the intermediate
%   shaft, whose spans are those of the shaft calculation; then the carrier with the planets,
%   the ring in a wall of the housing; the coupling that joins the carrier with the propeller
%   shaft (gbd.cad.plan.coupling) and after it the wall with the inner roller of that shaft.
%   In front of that wall the housing is a nose: its length gives the propeller shaft the
%   span of its calculation. The sun floats on the end of the intermediate shaft.
%   The plate between the stages is a part of its own. One with a half of the housing it would
%   shut a stage in. The rear half takes the first stage, the front half the planetary stage
%   and the propeller shaft, each from its open end.

[t, s1, s2] = deal(L.t, L.s1, L.s2);
a = s1.g.a;
w = gbd.cad.rule('housing_wall');
c = gbd.cad.rule('running_clearance');
[z1, side] = deal(gbd.cad.rule('stage_side'), gbd.cad.rule('carrier_side'));
tc = gbd.cad.rule('carrier_plate_ratio') * s2.b;
wall1 = s1.b + 2 * z1;
zP = wall1 + side + tc;                    % the planets
play = gbd.cad.rule('planet_side_clearance');
zA = zP - play - tc;                       % the outer face of the rear carrier plate
K = gbd.cad.plan.coupling(L, in, zP + s2.b + play, tc);
wall2 = K.from + w / 2;
span1 = s1.b + in.span1_extra;
stage = struct('ends', z1 + s1.b / 2 + [-1 1] * span1 / 2, 'face', z1, 'lo', z1 + s1.b, 'hi', zA);
[bi, tight1] = gbd.cad.plan.bearingRow('pinion', L.inp.sh.d_o, sel, stage);
[bm, tight2] = gbd.cad.plan.bearingRow('mid', L.mid.sh.d_o, sel, stage);
bp = gbd.cad.plan.bearingRow('prop', L.prop.sh.d_o, sel, struct('span', in.prop_span, ...
    'from', K.from));
[zones, rear] = gbd.cad.plan.zonesOf(bp, wall2 + w / 2);

[pair, thin, Q.sized] = gbd.cad.plan.offsetPair(t, s1, in, struct('z', z1, 'src', 'L.s1.', 'srcT', 'L.t.', 'group', 1, ...
    'd_o', L.mid.sh.d_o, 'srcBore', 'L.mid.sh.d_o', 'mass', L.mass.gear2, 'inp', L.inp, 'bearings', bi, 'rear', 0, ...
    'massPinion', L.mass.pinion + rgb_mass('shaft', in, L.inp.sh.d_o, L.inp.sh.d_i, span1 + 60)));
mid = struct('id', 'mid_shaft', 'sh', L.mid.sh, 'stations', [gbd.cad.plan.station(bm), ...
    gbd.cad.plan.station(z1, z1 + s1.b, 'seat'), gbd.cad.plan.station(zP, zP + s2.b, 'spline')], ...
    'flange', [], 'xy', [0 0], 'src', 'L.mid.sh.', ...
    'mass', rgb_mass('shaft', in, L.mid.sh.d_o, L.mid.sh.d_i, span1 + 60));
hub = struct('d', L.prop.sh.d_o, 'L', K.hub_L, 'size', K.hub, 'src', 'L.prop.sh.d_o', 'on', K.part);
[stage2, on, drive, hold] = gbd.cad.plan.planetaryParts(in, struct('t', t, 's', s2, 'tag', '', 'group', 2, 'z', zP, ...
    'D_h', L.env.D_h, 'srcD', 'L.env.D_h', 'srcT', 'L.t.', 'srcS', 'L.s2.', 'ringOn', 'housing_front', ...
    'hub', hub, 'drive', mid, 'mass', L.mass));
prop = gbd.cad.plan.shaftPart('prop_shaft', gbd.cad.plan.propShaft(L, in, ...
    gbd.cad.plan.station(K.shaft(1), K.shaft(2), 'spline'), bp));

plate = stage.ends(2);                     % the plate about the middle of its rollers
joint = plate + [-1 1] * gbd.cad.rule('housing_plate_t') / 2;
walls = [rear({[0 a], bi(1:2); [0 0], bm(1:2)}), ...
    gbd.cad.plan.wall('mid', 'stage', plate, {[0 a], bi(3); [0 0], bm(3)}), ...
    gbd.cad.plan.wall('front', 'ring', zP + s2.b / 2, [0 0 L.env.D_h s2.b zP], [], true, hold), ...
    gbd.cad.plan.wall('front', 'inner', wall2, {[0 0], bp(1)}), ...
    gbd.cad.plan.wall('front', 'front', zones(end, 2), {[0 0], bp(2:3)})];
cast = struct('circles', [0 0 L.env.D_z; 0 a L.env.D_z], 'zones', zones, ...
    'joint', joint, 'walls', walls, 'relief', [], 'mass', L.mass.housing, 'ribs', gbd.cad.plan.ribRule(zones), ...
    'bolt', in.joint_bolt);
housing = gbd.cad.plan.housingParts(cast);
Q.sized = [Q.sized, K.sized];

Q.parts = {pair, stage2, gbd.cad.plan.splineParams(prop, K), gbd.cad.plan.couplingPart(K), housing, ...
    gbd.cad.plan.bearingParts('pinion', bi, [0 a], L.inp.sh.d_o, 'L.inp.sh.d_o', in), ...
    gbd.cad.plan.bearingParts('mid', bm, [0 0], L.mid.sh.d_o, 'L.mid.sh.d_o', in), ...
    gbd.cad.plan.bearingParts('prop', bp, [0 0], L.prop.sh.d_o, 'L.prop.sh.d_o', in)};
Q.on = [{'pinion', 'housing_rear'; 'gear', drive}; on; {'prop_shaft', 'housing_front'; K.part, 'prop_shaft'; ...
    'housing_mid', 'housing_rear'; 'housing_front', 'housing_mid'; 'brg_pinion', 'pinion'; 'brg_mid', drive; 'brg_prop', 'prop_shaft'}];
Q.cast = cast;
Q.walls = walls;
Q.joint = joint;
Q.ends = [zones(1, 1), zones(end, 2)];
Q.axes = struct('name', {'output', 'input'}, 'xy', {[0 0], [0 a]});
Q.spans = [gbd.cad.plan.span('pinion', bi, span1), gbd.cad.plan.span(drive, bm, span1), ...
    gbd.cad.plan.span('prop_shaft', bp, in.prop_span)];
Q.coupling = K;
Q.findings = [thin, tight1, tight2];
end
