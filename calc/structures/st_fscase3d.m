function Q = st_fscase3d(in, L, B, gi, Hmax, support)
%ST_FSCASE3D  3-D check of the first-stage case on its CATIA geometry (step 3.5).
%   Q = st_fscase3d(in, L, B, gi)
%   Q = st_fscase3d(in, L, B, gi, Hmax)
%   Q = st_fscase3d(in, L, B, gi, Hmax, 'flange')
%
%   in = st_inputs, L = st_loads, B = st_bolts (flange moment), gi =
%   gd_inputs. Geometry: in.fs_step, the first-stage case with its 30 tapped
%   flange holes ending 2 mm above the pad bottom (at the full 12 mm depth of
%   step 3.1 they break onto the wall edge and the CATIA body is not a
%   closed solid) and, since Hamit's mount card A, the 16 mm rear wall.
%   The flange holes are on PCD 290 as in the CATIA body; the PCD 308 / OD 325
%   joint of step 3.6 (dy_inputs) is not in it. A357-T6, quadratic
%   tetrahedra, the bearing bores meshed at in.fs.h_bore.
%   Support 'mount' (the step 3.1 layout): the 12 holes of the engine mount
%   ring (ICD-24 placeholder) held fixed, both half faces of each hole, i.e.
%   the bolts and dowels as rigid (TBR, engine maker); all propeller loads
%   pass through the case.
%   Support 'flange' (the alternative of Section 3.5): the engine and nacelle
%   mounts take the propeller loads at the planetary case flange, so the
%   first-stage case hangs on its 30 flange bolt holes (held fixed) and
%   carries only its gear forces and its own mass at 2.5 g (limit) or 1 g.
%   Loads, both through tractions that are zero outside their area:
%     - from the planetary case on the bolt ring (z = 0, r 129.5..153.5 mm,
%       the contact annulus of the case flange): thrust and the flange
%       moment as linear axial stress, the ring reaction torque as shear
%       (it reaches the first-stage case through the dowels) and the net
%       radial bearing load;
%     - the first-stage gear forces on the pinion bearing bores (PT axis)
%       and the intermediate shaft bores (propeller axis), at the CAD roller
%       bearings (in.fs.z_brg: NU2209 / NU2210 centres z -25 and -127 mm,
%       in.fs.L_seat wide), half on each, each bore normalised by its own
%       band area, equal and opposite: tangential force along x, separating
%       force along y, and the moment of the axial force at the pitch point
%       as a couple +-F_a r_w / L_b along y (L_b = 0.102 m); the axial force
%       on the four-point contact seat of each shaft (in.fs.qj: QJ209 /
%       QJ210). Both half-cylinder faces of every bore and hole are picked
%       (the faces are split on the seams).
%   Force directions from the helix hands (pinion right-hand, gear
%   left-hand) for the PT turning about -z or +z (in.fs.rot; SYS-07 and
%   ICD-01 leave the sense open): on the pinion bores (-sg w q F_t, sg F_r,
%   w q F_a) with w the PT sense, q = 1 driving and -1 for the reverse
%   torque of LD-08 (coast flank: F_t, F_a and the couple reverse, F_r
%   does not), sg = sign(y_pt); the ring torque follows w q. Every case is
%   solved for both senses and the larger result is kept.
%   Cases: limit (LD-05 at the flange, LD-01 torque and gear forces x
%   1.375) with the casting factor; LD-08 (the sudden-stop torque, gear
%   forces x L.k08 reversed, 1 g; at the mount also the ring torque at
%   LD-08 and the 1 g propeller weight); fatigue (mean: 1 g, 18 kN thrust,
%   MCT torque and gear forces; amplitude: the 1P moment at the flange),
%   Goodman; first-stage alignment at MCT: the relative displacement of
%   the pinion and gear axes between the front and rear bearings along x
%   (the line of action of the tangential force) over the face width,
%   against the step 2.4 f_ma of the first-stage mesh.
%   Load balance (Q.balance, limit case): the traction applied on the
%   bores of each shaft integrated over their boundary triangles (16
%   points each, for the band edges) and its moment about the mesh centre
%   on the shaft axis, against the gear forces.
%   Output Q: m [kg], n_nodes, sig_lim, n_y, n_u (and sig_rot per sense),
%   sig_08, n_y08, n_u08 (per sense and the larger), fatigue (sa, sm, n_f),
%   slope_um (over the 52 mm face), dcd_um (centre distance change), each
%   the larger of the two senses, balance, R_lim.
%   Source: Phase 3 report, Section 3.5 ("First-stage case").

if nargin < 5 || isempty(Hmax), Hmax = in.Hmax; end
if nargin < 6, support = 'mount'; end
fs = in.fs;
ypt = fs.y_pt;
g = fegeometry(in.fs_step);
% faces (taken on the geometry, before the mesh, so that the bores can be meshed finer)
th = (0:11) * 2 * pi / 12;  rm = fs.r_hole;           % mount ring holes: both halves, off the radial seams
pm = [fs.r_mount * cos(th) - rm * sin(th), fs.r_mount * cos(th) + rm * sin(th); ...
      ypt + fs.r_mount * sin(th) + rm * cos(th), ypt + fs.r_mount * sin(th) - rm * cos(th)];
f_mount = unique(arrayfun(@(k) nearestFace(g, [pm(:, k)', -0.166]), 1:size(pm, 2)));
f_top = nearestFace(g, [0.140 0.010 0]);
tb = (0:29) * 2 * pi / 30;  rh = 0.0025;              % bolt holes: both halves, off the radial seams
pb = [0.145 * cos(tb) - rh * sin(tb), 0.145 * cos(tb) + rh * sin(tb); 0.145 * sin(tb) + rh * cos(tb), 0.145 * sin(tb) - rh * cos(tb)];
f_bolt = unique(arrayfun(@(k) nearestFace(g, [pb(:, k)', -0.005]), 1:size(pb, 2)));
f_pin = unique(arrayfun(@(p) nearestFace(g, p{1}), {[0, ypt + fs.r_seat, -0.023], [0, ypt - fs.r_seat, -0.023], ...
                                                   [0, ypt + fs.r_seat, -0.140], [0, ypt - fs.r_seat, -0.140]}));
f_mid = unique(arrayfun(@(p) nearestFace(g, p{1}), {[0, fs.r_mid, -0.023], [0, -fs.r_mid, -0.023], ...
                                                   [0, fs.r_mid, -0.140], [0, -fs.r_mid, -0.140]}));
assert(numel(f_bolt) == 60 && numel(f_pin) == 4 && numel(f_mid) == 4 && numel(f_mount) == 24, ...
       'st_fscase3d: %d bolt, %d mount, %d pinion, %d gear faces', numel(f_bolt), numel(f_mount), numel(f_pin), numel(f_mid));
m0 = femodel(AnalysisType='structuralStatic', Geometry=g);
m0.MaterialProperties = materialProperties(YoungsModulus=in.al.E, PoissonsRatio=in.al.nu, MassDensity=in.al.rho);
m0 = generateMesh(m0, Hmax=Hmax, Hface={[f_pin f_mid], fs.h_bore}, GeometricOrder='quadratic');
msh = m0.Geometry.Mesh;
N = msh.Nodes;  z = N(3, :)';
Q.n_nodes = size(N, 2);
Q.m = volume(msh) * in.al.rho;
M1 = gd_meshes(gi);
g1 = M1(1).g;
Ft = 2000 * gi.T_PT / g1.dw1;  Fr = Ft * tan(g1.alpha_wt);  Fa = Ft * tan(g1.beta);
Q.F1 = [Ft Fr Fa];
Atop = pi * (0.1535^2 - 0.1295^2);  Itop = pi / 4 * (0.1535^4 - 0.1295^4);  Jtop = 2 * Itop;
rw = [g1.dw1, g1.dw2] / 2000;                         % m, working pitch radii of pinion and gear
zb = fs.z_brg;  Lb = zb(1) - zb(2);  sg = sign(ypt);  % roller bearing centres; arm 0.102 m; pinion axis at y_pt
rb = [fs.r_seat, fs.r_mid];
W = in.m_prop * in.g;

    function t = top_tr(region, ~, Fax, Mx, T, Fy)
        r = hypot(region.x, region.y);
        on = r > 0.1295 & r < 0.1535;
        sz = Fax / Atop + Mx * region.y / Itop;       % axial, the propeller pulls (+z) and bends about x
        tt = T * r / Jtop;
        t = [on .* (-tt .* region.y ./ r); on .* (tt .* region.x ./ r + Fy / Atop); on .* sz];
    end
    function t = seat_tr(region, ~, F, ca, j)
        % shaft j (1 pinion, 2 gear) with bore radius rb(j): F(1), F(2) half on each roller bearing band, the
        % couple ca on y (+ front, - rear); the axial force F(3) on the four-point contact seat
        Ab = 2 * pi * rb(j) * fs.L_seat;
        front = abs(region.z - zb(1)) <= fs.L_seat / 2;  rear = abs(region.z - zb(2)) <= fs.L_seat / 2;
        on = front | rear;
        ax = abs(region.z - fs.qj(j, 1)) <= fs.qj(j, 2);
        t = [on * F(1) / 2 / Ab; (on * F(2) / 2 + (front - rear) * ca) / Ab; ax * F(3) / (4 * pi * rb(j) * fs.qj(j, 2))];
        t = t .* ones(3, numel(region.x));
    end
    function Fp = gear_forces(k, w, q)
        % tooth force on the pinion (its bores take it; the gear bores the opposite), right-hand pinion
        Fp = k * [-sg * w * q * Ft, sg * Fr, w * q * Fa];
    end
    function R = run(Fax, Mx, T, Fy, k, nz, w, q)
        mm = m0;
        if strcmp(support, 'mount')
            mm.FaceBC(f_mount) = faceBC(Constraint='fixed');
            mm.FaceLoad(f_top) = faceLoad(SurfaceTraction=@(r, s) top_tr(r, s, Fax, Mx, w * q * T, Fy));
        else
            mm.FaceBC(f_bolt) = faceBC(Constraint='fixed');
            if nz ~= 0, mm.CellLoad = cellLoad(Gravity=[0; -9.81 * nz; 0]); end
        end
        Fp = gear_forces(k, w, q);
        mm.FaceLoad(f_pin) = faceLoad(SurfaceTraction=@(r, s) seat_tr(r, s, Fp, sg * rw(1) * Fp(3) / Lb, 1));
        mm.FaceLoad(f_mid) = faceLoad(SurfaceTraction=@(r, s) seat_tr(r, s, -Fp, sg * rw(2) * Fp(3) / Lb, 2));
        R = solve(mm);
    end

away = true(size(z));
for t = th
    away = away & hypot(N(1, :)' - fs.r_mount * cos(t), N(2, :)' - (ypt + fs.r_mount * sin(t))) > fs.r_hole + 0.006;
end
for t = (0:29) * 2 * pi / 30
    away = away & ~(hypot(N(1, :)' - 0.145 * cos(t), N(2, :)' - 0.145 * sin(t)) < 0.0025 + 0.006 & z > -0.016);
end
rot = fs.rot;
% limit (LD-05 at the flange, LD-01) and LD-08, both senses of the PT rotation
for j = 1:numel(rot)
    R = run(in.F_ax, B.M_flange, L.T_ring_lim, L.R_in + L.R_out, in.K_over, in.nz, rot(j), 1);
    Q.sig_rot(j) = max(R.VonMisesStress(away)) / 1e6;
    if j == 1 || Q.sig_rot(j) > max(Q.sig_rot(1:j - 1)), Q.R_lim = R; end
    R8 = run(0, W * in.bolt.z_prop, L.k08 * L.T_ring_mct, sum(L.W1), L.k08, 1, rot(j), -1);
    Q.sig_08_rot(j) = max(R8.VonMisesStress(away)) / 1e6;
end
[Q.sig_lim, jw] = max(Q.sig_rot);
Q.n_y = in.al.sy / (in.k_cast * Q.sig_lim);
Q.n_u = in.al.su / (1.5 * in.k_cast * Q.sig_lim);
Q.sig_08 = max(Q.sig_08_rot);
Q.n_y08 = in.al.sy / (in.k_cast * Q.sig_08);
Q.n_u08 = in.al.su / (1.5 * in.k_cast * Q.sig_08);
Q.rot_lim = rot(jw);
% load balance of the limit case: what the bores of each shaft receive against the gear forces
Fb = boundary_triangles(msh);
Fp = gear_forces(in.K_over, rot(jw), 1);
fc = {f_pin, f_mid};  yax = [ypt 0];  sgn = [1 -1];  ca = sg * rw * Fp(3) / Lb;
for j = 1:2
    [Fj, Mj] = applied(msh, Fb, fc{j}, @(r) seat_tr(r, [], sgn(j) * Fp, ca(j), j), [0, yax(j), mean(zb)]);
    Q.balance(j) = struct('shaft', j, 'F_applied', Fj, 'F_intended', sgn(j) * Fp, ...
                          'M_applied', Mj(1), 'M_intended', -sg * rw(j) * Fp(3));   % moment of the tooth force about x
end
% fatigue (the sense of the governing limit case)
Rm = run(in.thrust, W * in.bolt.z_prop, L.T_ring_mct, L.W1(1) + L.W1(2), 1, 1, rot(jw), 1);
Ra = run(0, in.M_1P, 0, 0, 0, 0, rot(jw), 1);
sm = Rm.VonMisesStress / 1e6;  sa = Ra.VonMisesStress / 1e6;
nf = 1 ./ (in.k_cast * (sa / in.al.sf + sm / in.al.su));
nf(~away) = Inf;
[Q.fatigue.n_f, i] = min(nf);
Q.fatigue.sa = sa(i);  Q.fatigue.sm = sm(i);
% first-stage alignment at MCT (gear forces only), at the roller bearings, both senses
pick = @(xc, yc, rr, zc) abs(hypot(N(1, :)' - xc, N(2, :)' - yc) - rr) < 1e-3 & abs(z - zc) <= fs.L_seat / 2;
pf = pick(0, ypt, fs.r_seat, zb(1));  pr = pick(0, ypt, fs.r_seat, zb(2));
gf = pick(0, 0, fs.r_mid, zb(1));  gr = pick(0, 0, fs.r_mid, zb(2));
for j = 1:numel(rot)
    Rg = run(0, 0, 0, 0, 1, 0, rot(j), 1);
    ux = Rg.Displacement.ux;  uy = Rg.Displacement.uy;
    Q.slope_rot(j) = abs(mean(ux(pf)) - mean(ux(gf)) - mean(ux(pr)) + mean(ux(gr))) / Lb * gi.s1.b * 1e3;   % um
    Q.dcd_rot(j) = (mean(uy(gf)) - mean(uy(pf)) + mean(uy(gr)) - mean(uy(pr))) / 2 * 1e6;
end
Q.slope_um = max(Q.slope_rot);
[~, jd] = max(abs(Q.dcd_rot));
Q.dcd_um = Q.dcd_rot(jd);
Q.f_ma = M1(1).f_ma;
Q.u_max_mm = max(sqrt(Q.R_lim.Displacement.ux.^2 + Q.R_lim.Displacement.uy.^2 + Q.R_lim.Displacement.uz.^2)) * 1e3;
Q.support = support;
end

function Fb = boundary_triangles(msh)
% boundary triangles of the tetrahedral mesh (corner nodes), as indices into msh.Nodes
T = double(msh.Elements(1:4, :))';
[u, ~, j] = unique(T(:));
Fb = u(freeBoundary(triangulation(reshape(j, size(T)), msh.Nodes(:, u)')));
end

function [F, M] = applied(msh, Fb, faces, tfun, c0)
% resultant [N] and moment about c0 [N m] of a traction tfun(region) on a set of faces, integrated over their
% boundary triangles with 16 points each (the tractions jump at the band edges)
nd = findNodes(msh, 'region', 'Face', faces);
sel = all(ismember(Fb, nd), 2);
X = msh.Nodes;
P1 = X(:, Fb(sel, 1));  P2 = X(:, Fb(sel, 2));  P3 = X(:, Fb(sel, 3));
a = 0.5 * vecnorm(cross(P2 - P1, P3 - P1));
[l1, l2] = meshgrid(((0:3) + 0.5) / 4);               % 16 points of a 4 x 4 grid folded into the triangle
l1 = l1(:)';  l2 = l2(:)';
flip = l1 + l2 > 1;  l1(flip) = 1 - l1(flip);  l2(flip) = 1 - l2(flip);
F = zeros(1, 3);  M = zeros(1, 3);
for q = 1:numel(l1)
    c = P1 + l1(q) * (P2 - P1) + l2(q) * (P3 - P1);
    t = tfun(struct('x', c(1, :), 'y', c(2, :), 'z', c(3, :)));
    w = a / numel(l1);
    F = F + (t * w')';
    M = M + sum(cross(c - c0(:), t .* w), 2)';
end
end
