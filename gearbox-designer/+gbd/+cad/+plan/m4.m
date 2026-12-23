function Q = m4(L, in, sel)
%M4 The parts and places of an M4 design: one planetary stage on one axis.
%   Q = gbd.cad.plan.m4(L, in, sel) for gbd.cad.partPlan: L the design, in its inputs, sel
%   the selected bearings. Q is what gbd.cad.plan.finish takes.
%
%   Along z, in mm, as in the 3-D view (drawM4): the carrier carrier_side behind the rear
%   wall, the ring in a wall of the housing; the coupling that joins the carrier with the
%   propeller shaft (gbd.cad.plan.coupling) and after it the wall with the inner roller of that
%   shaft. In front of that wall the housing is a nose: its length gives the propeller shaft
%   the span of its calculation. The shaft of the sun has no
%   bearing, it comes in through a hole in the rear wall with running_clearance all round.
%   Parting plane: behind the inner wall, as far as the flange of the front half needs. That
%   half carries the propeller shaft with the carrier, the rear half with the ring closes over
%   them.

[t, s] = deal(L.t, L.s);
[c, w, side] = deal(gbd.cad.rule('running_clearance'), gbd.cad.rule('housing_wall'), gbd.cad.rule('carrier_side'));
tc = gbd.cad.rule('carrier_plate_ratio') * s.b;
zP = side + tc;                            % the planets
K = gbd.cad.plan.coupling(L, in, zP + s.b + gbd.cad.rule('planet_side_clearance'), tc);
wall2 = K.from + w / 2;
bp = gbd.cad.plan.bearingRow('prop', L.prop.sh.d_o, sel, struct('span', in.prop_span, 'from', K.from));
[zones, rear] = gbd.cad.plan.zonesOf(bp, wall2 + w / 2);

hub = struct('d', L.prop.sh.d_o, 'L', K.hub_L, 'size', K.hub, 'src', 'L.prop.sh.d_o', 'on', K.part);
[quill, Q.sized] = gbd.cad.plan.quill(L.quill, zP + s.b, s.b, in);
[stage, on, ~, hold] = gbd.cad.plan.planetaryParts(in, struct('t', t, 's', s, 'tag', '', 'group', 1, 'z', zP, ...
    'D_h', L.env.D_h, 'srcD', 'L.env.D_h', 'srcT', 'L.t.', 'srcS', 'L.s.', 'ringOn', 'housing_rear', ...
    'hub', hub, 'drive', quill, 'mass', L.mass));
prop = gbd.cad.plan.shaftPart('prop_shaft', gbd.cad.plan.propShaft(L, in, ...
    gbd.cad.plan.station(K.shaft(1), K.shaft(2), 'spline'), bp));

joint = wall2 - w / 2 - gbd.cad.rule('housing_flange_t');
walls = [rear({}), ...
    gbd.cad.plan.wall('rear', 'ring', zP + s.b / 2, [0 0 L.env.D_h s.b zP], [], true, hold), ...
    gbd.cad.plan.wall('front', 'inner', wall2, {[0 0], bp(1)}), ...
    gbd.cad.plan.wall('front', 'front', zones(end, 2), {[0 0], bp(2:3)})];
walls(1).passes = [0 0 L.quill.sh.d_o + 2 * c];
cast = struct('circles', [0 0 L.env.D_z], 'zones', zones, ...
    'joint', joint, 'walls', walls, 'relief', [], 'mass', L.mass.housing, 'ribs', gbd.cad.plan.ribRule(zones), ...
    'bolt', in.joint_bolt);
housing = gbd.cad.plan.housingParts(cast);
Q.sized = [Q.sized, K.sized];

Q.parts = {stage, gbd.cad.plan.splineParams(prop, K), gbd.cad.plan.couplingPart(K), housing, ...
    gbd.cad.plan.bearingParts('prop', bp, [0 0], L.prop.sh.d_o, 'L.prop.sh.d_o', in)};
Q.on = [on; {'prop_shaft', 'housing_front'; K.part, 'prop_shaft'; 'housing_front', 'housing_rear'; 'brg_prop', 'prop_shaft'}];
Q.cast = cast;
Q.walls = walls;
Q.joint = joint;
Q.ends = [zones(1, 1), zones(end, 2)];
Q.axes = struct('name', 'output', 'xy', [0 0]);
Q.spans = gbd.cad.plan.span('prop_shaft', bp, in.prop_span);
Q.coupling = K;
Q.findings = [];
end
