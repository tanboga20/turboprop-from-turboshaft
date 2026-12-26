function p = coupling(id, K)
%COUPLING The crowned spline coupling: a short hollow shaft with a joint at each end.
%   p = gbd.cad.part.coupling(id, K), a part of gbd.cad.newPart: K the sizes of
%   gbd.cad.plan.coupling (d, d_i, L, arm, D_out, t, m, z, p, crown_R, crown_drop, angle_max).
%   Lengths in mm.
%
%   The part turns about Z. From z = 0 to L its outside, of the diameter d, carries the
%   crowned teeth that sit in the hub of the carrier. The mouth of the diameter D_out follows;
%   behind its bottom, t thick, it is bored to d and takes the crowned teeth of the
%   propeller shaft over its last L. The bore d_i of the shaft goes on through the bottom.
%   The teeth are not modelled, as on every spline of the model; the rings that hold the part
%   along the axis neither.
%     features  'Body' ('Shaft'), args.profile
%     surfaces  spline_1 (spline_seat, the teeth in the carrier), spline_2 (spline_seat, the inner
%               teeth over the shaft)
%     refs      AXIS_Z; REF_A at z = 0
%   Group 3 (shafts), material carb_steel, its volume that of the profile.

c = gbd.cad.rule('running_clearance');
e = gbd.cad.rule('shaft_edge_chamfer');
f = gbd.cad.rule('shoulder_fillet');
[ri, r, R] = deal(K.d_i / 2, K.d / 2, K.D_out / 2);
z1 = K.L + c;                                  % the mouth begins
z2 = z1 + K.t;                                 % its bottom ends
z3 = K.arm + K.L;
opts = struct('group', 3, 'src', struct('d_o', 'L.prop.sh.d_o', 'd_i', 'L.prop.sh.d_i'));
p = gearStart(id, 'shaft', 'carb_steel', opts);
p.refs(end + 1) = struct('name', 'REF_A', 'type', 'plane', 'z', 0, 'use', 'axial');
size_ = 'calc:gbd.cad.plan.crownedSpline';
rows = {'d_o', K.d, 'mm', ''; 'd_i', K.d_i, 'mm', ''; 'length', z3, 'mm', 'layout'
    'D_mouth', K.D_out, 'mm', 'rule:coupling_outer_ratio'; 'mouth_wall', K.t, 'mm', 'rule:coupling_outer_ratio'
    'spline_L', K.L, 'mm', size_; 'spline_m', K.m, 'mm', 'rule:coupling_module'; 'spline_z', K.z, '–', size_
    'joint_arm', K.arm, 'mm', 'layout'; 'crown_R', K.crown_R, 'mm', 'rule:coupling_crown_shift'
    'crown_drop', K.crown_drop, 'mm', 'rule:coupling_crown_shift'
    'angle_max', rad2deg(K.angle_max), '°', 'rule:coupling_angle_max'
    'end_chamfer', e, 'mm', 'rule:shaft_edge_chamfer'; 'fillet', f, 'mm', 'rule:shoulder_fillet'};
for k = 1:size(rows, 1)
    p = gearParam(p, opts, rows{k, :});
end
p.surfaces = [gearSurface('spline_1', 'spline_seat', K.d, 0, K.L), gearSurface('spline_2', 'spline_seat', K.d, K.arm, z3)];

seg = gearPath([ri 0; r - e, 0; r e; r, z1 - f; r + f, z1; R z1; R z3; r z3; r z2; ri z2]);
seg(4) = struct('type', 'arc', 'p', [r, z1 - f; r + f, z1], 'c', [r + f, z1 - f], 'ccw', false);
p = gearBody(p, 'Body', seg, 0);
end
