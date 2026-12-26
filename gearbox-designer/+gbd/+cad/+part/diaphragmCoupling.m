function p = diaphragmCoupling(id, K)
%DIAPHRAGMCOUPLING The coupling with two thin discs, or the flange that holds it on the shaft.
%   p = gbd.cad.part.diaphragmCoupling('coupling_disc', K), a part of gbd.cad.newPart: two rims, the discs
%   that reach inwards from them, and the tube that joins the discs. K the sizes of
%   gbd.cad.plan.diaphragms. The part is welded or machined from one piece and turns about Z; z = 0
%   is the face of its rear rim, which lies on the front plate of the carrier. The thickness of a
%   disc falls with 1/r² from the tube to the rim, here in six straight steps on each side.
%     features  'Body' ('Shaft'), args.profile
%     surfaces  rim_1 and rim_2 (shoulder, the faces towards the carrier and the flange)
%     refs      AXIS_Z; REF_A at z = 0
%   p = gbd.cad.part.diaphragmCoupling('coupling_hub', K): the hub on the spline at the end of the
%   propeller shaft with the flange that holds the front rim; z = 0 is its rear end.
%     surfaces  spline_1 (spline_seat), rim (shoulder, the face towards the rim of the discs)
%   Group 3 (shafts), material carb_steel. The bolts of the rims are in layout.coupling.bolts and layout.hardware; the
%   teeth of the spline and the bolt holes are not modelled. The outer edges at the ends of both parts have
%   the chamfer of rule('shaft_edge_chamfer'); the bore keeps its full length for the teeth.

opts = struct('group', 3, 'src', struct());
calc = 'calc:gbd.cad.plan.diaphragms';
e = gbd.cad.rule('shaft_edge_chamfer');
p = gearStart(id, 'shaft', 'carb_steel', opts);
p.refs(end + 1) = struct('name', 'REF_A', 'type', 'plane', 'z', 0, 'use', 'axial');
if strcmp(id, 'coupling_disc')
    [c, a] = deal(K.r(1), K.r(2));
    r = linspace(c, a, 7).';
    t = max(K.t_disc(1) * (c ./ r).^2, K.t_disc(2)) / 2;
    [m1, m2] = deal(K.rim_t / 2, K.rim_t / 2 + K.arm);          % the middles of the discs
    z = K.rim_t + K.arm;
    rows = {'d_i', 2 * K.tube(1), 'mm'; 'tube_d', 2 * c, 'mm'; 'disc_d', 2 * a, 'mm'; 'd_o', 2 * K.rim_R, 'mm'; 'length', z, 'mm'
        'disc_t_hub', K.t_disc(1), 'mm'; 'disc_t_rim', K.t_disc(2), 'mm'; 'rim_t', K.rim_t, 'mm'
        'joint_arm', K.arm, 'mm'; 'disc_k', K.k, 'N·m/rad'; 'angle_max', rad2deg(K.angle), '°'
        'bolt_n', K.bolts.n, '–'; 'bolt_circle', K.bolts.circle, 'mm'; 'bolt_d', sscanf(K.bolts.thread, 'M%f'), 'mm'};
    p.surfaces = [gearSurface('rim_1', 'shoulder', 2 * K.rim_R, 0, 0), gearSurface('rim_2', 'shoulder', 2 * K.rim_R, z, z)];
    path = [K.tube(1), m1 - t(1); c, m1 - t(1); r(2:end), m1 - t(2:end); a, 0; K.rim_R - e, 0; K.rim_R, e; K.rim_R, K.rim_t; a, K.rim_t
        flipud([r, m1 + t]); [r, m2 - t]; a, z - K.rim_t; K.rim_R, z - K.rim_t; K.rim_R, z - e; K.rim_R - e, z; a, z
        flipud([r, m2 + t]); K.tube(1), m2 + t(1)];
else
    L = K.z2 + K.rim_t / 2 + K.flange_t - K.shaft(1);
    from = L - K.flange_t;
    opts.src = struct('d_i', 'L.prop.sh.d_o');
    rows = {'d_i', K.d, 'mm'; 'd_o', 2 * K.hub_R, 'mm'; 'flange_d', 2 * K.rim_R, 'mm'; 'length', L, 'mm'
        'flange_t', K.flange_t, 'mm'; 'spline_L', K.L, 'mm'; 'bolt_n', K.bolts.n, '–'; 'bolt_circle', K.bolts.circle, 'mm'; 'bolt_d', sscanf(K.bolts.thread, 'M%f'), 'mm'};
    p.surfaces = [gearSurface('spline_1', 'spline_seat', K.d, 0, L), gearSurface('rim', 'shoulder', 2 * K.rim_R, from, from)];
    path = [K.d / 2, 0; K.hub_R - e, 0; K.hub_R, e; K.hub_R, from; K.rim_R, from; K.rim_R, L - e; K.rim_R - e, L; K.d / 2, L];
end
for k = 1:size(rows, 1)
    p = gearParam(p, opts, rows{k, :}, calc);
end
p = gearParam(p, opts, 'end_chamfer', e, 'mm', 'rule:shaft_edge_chamfer');
p = gearBody(p, 'Body', gearPath(path), 0);
end
