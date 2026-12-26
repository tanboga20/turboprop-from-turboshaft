function Q = m0(L, in, sel, lined)
%M0 The parts and places of an M0 design: one offset helical stage.
%   Q = gbd.cad.plan.m0(L, in, sel, lined) for gbd.cad.partPlan: L the design, in its inputs, sel
%   the selected bearings, lined [true] for steel liners round the main bearings
%   (gbd.cad.plan.linerSeat). Q is what gbd.cad.plan.finish takes.
%
%   Along z, in mm: the stage stage_side behind the rear wall, as in the 3-D view (drawM0).
%   The gear sits on the propeller shaft midway between its rollers, which are the span of
%   the shaft calculation apart (gbd.arch.layout.gearPropShaft). So the inner roller stands
%   behind the rear wall, at the end of a nose, and the outer one with the QJ in a nose in
%   front of the inner wall. The pinion shaft has the span b + span1_extra of its own
%   calculation about the same stage; its front roller sits in the inner wall.
%   Parting plane: behind the inner wall, as far as the flange of the front half needs. That
%   half takes the propeller shaft with its gear, the rear half closes over them.

if nargin < 4
    lined = true;
end
s = L.s;
a = s.g.a;
[w, grow, th] = gbd.cad.plan.wallOf(in);
z1 = gbd.cad.rule('stage_side');
span1 = s.b + in.span1_extra;
alloy = gbd.cad.plan.linerMetal(in);
bi = gbd.cad.plan.bearingRow('pinion', L.inp.sh.d_o, sel, struct('ends', z1 + s.b / 2 + [-1 1] * span1 / 2, ...
    'face', z1, 'lo', z1 + s.b, 'hi', Inf, 'lined', lined, 'cast', alloy, 'closed', true, 'load', in.axial.pinion));
bp = gbd.cad.plan.bearingRow('prop', L.prop.sh.d_o, sel, struct('span', in.prop_span, 'gear', z1 + [0 s.b], ...
    'lined', lined, 'cast', alloy, 'load', in.axial.prop));

[zones, rear] = gbd.cad.plan.zonesOf(bp, bi(3).z + bi(3).B, th, true);
[pair, thin, Q.sized] = gbd.cad.plan.offsetPair(L.t, s, in, struct('z', z1, 'src', 'L.s.', 'srcT', 'L.t.', 'group', 1, ...
    'd_o', L.prop.sh.d_o, 'srcBore', 'L.prop.sh.d_o', 'mass', L.mass.gear, 'inp', L.inp, 'bearings', bi, ...
    'rear', zones(1, 1), ...
    'massPinion', L.mass.pinion + rgb_mass('shaft', in, L.inp.sh.d_o, L.inp.sh.d_i, span1 + 60)));
prop = gbd.cad.plan.shaftPart('prop_shaft', ...
    gbd.cad.plan.propShaft(L, in, [gbd.cad.plan.station(bp(1)), gbd.cad.plan.station(z1, z1 + s.b, 'seat')], bp(2:3)));

step = zones(end, 1);                      % the front face of the inner wall
joint = step - th.front - gbd.cad.rule('housing_flange_t');
through = gbd.cad.plan.ringD(L.prop.sh.d_o, [bp.D]) + 2 * gbd.cad.rule('running_clearance');
if lined && bp(2).seat.z0 < step
    if isempty(bp(2).seat.hold)
        through = bp(2).seat.D_out;        % the liner starts in this wall: no thin skin behind it
    else
        through = max(through, bp(2).seat.hold.step.D);    % the wall is part of the step that holds the liner
    end
end
walls = [rear({[0 a], bi(1:2)}), ...
    gbd.cad.plan.wall('front', 'inner', step - th.front / 2, {[0 a], bi(3)}, ...
        [0 0 through]), ...
    gbd.cad.plan.wall('front', 'front', zones(end, 2), {[0 0], bp(2:3)})];
cast = struct('circles', [0 0 L.env.D_z; 0 a L.env.D_z] + [0 0 grow], 'zones', zones, ...
    'joint', joint, 'walls', walls, 'relief', [], 'mass', L.mass.housing, 'ribs', gbd.cad.plan.ribRule(zones, in), ...
    'wall', w, 'thick', th, 'bolt', in.joint_bolt);

Q.parts = {pair, prop, 'housing', ...
    gbd.cad.plan.bearingParts('pinion', bi, [0 a], L.inp.sh.d_o, 'L.inp.sh.d_o', in), ...
    gbd.cad.plan.bearingParts('prop', bp, [0 0], L.prop.sh.d_o, 'L.prop.sh.d_o', in)};
Q.on = {'pinion', 'housing_rear'; 'gear', 'prop_shaft'; 'prop_shaft', 'housing_front'; ...
    'housing_front', 'housing_rear'; 'brg_pinion', 'pinion'; 'brg_prop', 'prop_shaft'};
Q.cast = cast;
Q.walls = walls;
Q.joint = joint;
Q.ends = [zones(1, 1), zones(end, 2)];
Q.axes = struct('name', {'output', 'input'}, 'xy', {[0 0], [0 a]});
Q.spans = [gbd.cad.plan.span('pinion', bi, span1), ...
    gbd.cad.plan.span('prop_shaft', bp, in.prop_span)];
Q.coupling = struct('type', 'none', 'part', '');   % a helical gear with one mesh would tip on crowned teeth
Q.findings = [thin, gbd.cad.plan.overhung(prop, z1 + s.b / 2, bp)];
end
