function P = dy_planet_frf(in, pp, bands)
%DY_PLANET_FRF  Forced response of the planet on its rollers and meshes to the transmission error (DYN-03, DYN-04).
%   P = dy_planet_frf(in, pp, bands)
%
%   in = dy_inputs; pp = planet data: D_or, d_root, b, h_teeth [mm], E, nu,
%   rho, Z (rollers), Lwe [mm], F [N] (radial roller load), k_sp, k_pr
%   [N/m] (sun-planet and planet-ring mesh stiffness), c_sp, c_pr (load
%   asymmetry over the face, K_Hbeta - 1, step 2.4), alpha [rad] (working
%   pressure angle), psi_mesh [rad] (mesh patch), Ft [N] (static tangential
%   tooth force per mesh), Kv24 = [sun-planet planet-ring] and SF24 (planet-
%   side tooth-root safety factors); teeth (dy_teeth_inertia: m, J of the
%   involute teeth), z_roll [mm] (roller length on the bore), m_roller
%   [kg], Pd [m] (operating diametral clearance), K_pin (4 x 4 support
%   stiffness of the pin in the carrier, st_pin_support); bands = 3 x 2
%   [Hz], the 1x, 2x and 3x planetary mesh bands with the speed range.
%   The planet annulus (quadratic tetrahedra) is assembled with
%   assembleFEMatrices; the face loads use consistent nodal weights
%   (dy_face_weights), since that assembly leaves out surface tractions.
%   The rollers and the two meshes are springs added as full tensors
%   k n n' along their own directions; a soft axial spring (1e6 N/m) holds
%   the axial rigid motion. Mesh springs along the line of action on a root
%   patch at -90 deg (sun) and +90 deg (ring), both pushing towards the
%   planet centre.
%   The planet as built:
%   - teeth: the annulus at the steel density plus the involute teeth as a
%     surface mass on the root circle, radial and axial the tooth mass and
%     tangential set so that the polar inertia is that of the teeth;
%   - rollers: radial springs on the roller length z_roll of the bore, in
%     the loaded zone opposite the net mesh force (+x) with the operating
%     clearance Pd: Q = Qmax (1 - (1 - cos psi') / (2 eps))^(10/9) (load
%     zone parameter eps from the clearance and the roller deflection,
%     Qmax = F / (Z J_r(eps))), roller stiffness at the roller load (ISO/TR
%     1281-1 line contact); the rolling rollers of the loaded zone add their
%     effective mass on the bore (radial m_r / 4, tangential 3 m_r / 8 per
%     roller);
%   - pin: a rigid, massless body with the 4 x 4 support stiffness K_pin
%     (translations x, y and tilts about x, y at the mid-face; x tangential,
%     y radial outward), the rollers between the bore and the pin.
%   The study idealisation (teeth smeared into the annulus density, rollers
%   over the whole face, zero clearance, rigid pin) is solved too, for its
%   modes only (P.base, the check against an independent model in TC99).
%   Excitation of harmonic h: the transmission error TE_h (in.TE_planet) at
%   each mesh, a load k TE_h on its patch along its line of action, spread
%   over the face as 1 + c (2 z / b - 1). The sun and ring meshes are
%   separate load cases, combined with their relative phase phi swept over
%   0 ... 2 pi (envelope). Response by modal superposition (modes up to
%   in.f_cut_planet x the 3x band top, modal damping in.zeta) plus the
%   static residual.
%   Outputs per harmonic h (P.h(h)), over the band (in.n_freq points and the
%   modes inside it):
%   - Fd_sp, Fd_pr: dynamic tooth force at each mesh, the patch resultant
%     of k (TE - delta), envelope over phi [N];
%   - Kv_sp, Kv_pr = 1 + max Fd / (K_A F_t) (in.KA); SF_sp, SF_pr, the
%     tooth-root safety factors rescaled by K_v;
%   - Fr_sun, Fr_ring: the complex ring-mesh force for the sun and the ring
%     load cases (input of dy_case_frf);
%   - u_max [um]; sig_rim [MPa], the cycle-maximum von Mises of the annulus
%     (rim check), with sf_rim, its Goodman factor with the steady stress
%     of the static mesh forces (Pyrowear 53 core).
%   P.f_all, P.kind: the modes and their dominant rigid-body motion; P.mod,
%   the modal model of the mesh forces for dy_planet_forces (coupling to
%   the ring and case in dy_case_frf); P.m, P.J (planet mass and polar
%   inertia), P.zone (load zone: eps, Qmax, psi_l, n_loaded), P.m_rollers
%   (effective roller mass, radial and tangential); P.check_static (load
%   balance of the static solve); P.base (f, kind, m, J of the study
%   idealisation).
%   Source: Phase 3 report, Section 3.6 ("Planet").

A = planet_model(in, pp, true);
X = A.X;  N = A.N;  Tm = A.Tm;
% modes
f_cut = in.f_cut_planet * max(bands(:));
[Vm, w, P.f_all, P.kind] = planet_modes(A, f_cut);
% static: residuals of the unit TE loads (with the mesh springs), and the steady stress of the static mesh forces
% (on the bearing alone); load balance: the mesh forces add up to the bearing load 2 F_t, and the pin takes it
Us = [A.Kt \ [A.fs, A.fr], A.Kst \ A.fst];
Fpin = A.K_pin * Us(3 * N + 1:end, 3);
P.check_static = [sum(A.fst(1:N)) / (2 * pp.Ft) - 1, Fpin(1) / sum(A.fst(1:N)) - 1];
Sall = dy_tet10_stress(X, Tm, pp.E, pp.nu, [Vm(1:3 * N, :), Us(1:3 * N, :)]);
Sm = Sall(:, :, 1:end - 3);  Sres = Sall(:, :, end - 2:end - 1);  Sst = Sall(:, :, end);
vm_st = dy_vm_cycle(Sst, 0 * Sst) / 1e6;
gs = Vm' * A.fs;  gr = Vm' * A.fr;
As = A.As;  Ar = A.Ar;
% modal model of the mesh forces per unit TE (dy_planet_forces: any frequency, no interpolation)
P.mod = struct('w', w, 'gs', gs, 'gr', gr, 'AsV', full(As * Vm), 'ArV', full(Ar * Vm), 'AsU', full(As * Us(:, 1:2)), ...
               'ArU', full(Ar * Us(:, 1:2)), 'k_sp', pp.k_sp, 'k_pr', pp.k_pr, 'zeta', in.zeta);
P.Ft = pp.Ft;  P.KA = in.KA;  P.Kv24 = pp.Kv24;  P.SF24 = pp.SF24;
phi = linspace(0, 2 * pi, 25);  phi = phi(1:end - 1);
for h = 1:3
    TE = in.TE_planet(h) * 1e-6;
    fm_ = P.f_all(P.f_all >= bands(h, 1) & P.f_all <= bands(h, 2));
    fq = unique([linspace(bands(h, 1), bands(h, 2), in.n_freq), fm_, fm_ * 0.995, fm_ * 1.005]);
    fq = fq(fq >= bands(h, 1) & fq <= bands(h, 2));
    nq = numel(fq);
    R = struct('f', fq, 'Fd_sp', zeros(1, nq), 'Fd_pr', zeros(1, nq), 'Fr_sun', zeros(1, nq), 'Fr_ring', zeros(1, nq), ...
               'u_max', zeros(1, nq), 'sig_rim', zeros(1, nq));
    sf_rim = Inf;
    for k = 1:nq
        om = 2 * pi * fq(k);
        H = 1 ./ (w.^2 - om^2 + 2i * in.zeta * w * om);
        qs = TE * (H .* gs - gs ./ w.^2);  qr = TE * (H .* gr - gr ./ w.^2);   % modal parts, residual added below
        us = Vm * qs + TE * Us(:, 1);  ur = Vm * qr + TE * Us(:, 2);
        a_sp = pp.k_sp * TE - As * us;  b_sp = -As * ur;           % sun mesh: own TE, the ring case moves the patch
        a_pr = pp.k_pr * TE - Ar * ur;  b_pr = -Ar * us;
        R.Fd_sp(k) = abs(a_sp) + abs(b_sp);  R.Fd_pr(k) = abs(a_pr) + abs(b_pr);
        R.Fr_sun(k) = b_pr;  R.Fr_ring(k) = a_pr;
        Ss = tensorprod(Sm, qs, 3, 1) + TE * Sres(:, :, 1);
        Sr = tensorprod(Sm, qr, 3, 1) + TE * Sres(:, :, 2);
        um = 0;  sv = zeros(N, 1);
        for ph = phi
            u = us + exp(1i * ph) * ur;
            um = max(um, max(sqrt(abs(u(1:N)).^2 + abs(u(N + 1:2 * N)).^2 + abs(u(2 * N + 1:3 * N)).^2)));
            S = Ss + exp(1i * ph) * Sr;
            sv = max(sv, dy_vm_cycle(real(S), -imag(S)) / 1e6);
        end
        R.u_max(k) = um * 1e6;  R.sig_rim(k) = max(sv);
        sf_rim = min(sf_rim, min(1 ./ (sv / in.sigma_e.P53 + vm_st / in.su.P53)));
    end
    F0 = in.KA * pp.Ft;
    R.Kv_sp = 1 + max(R.Fd_sp) / F0;  R.Kv_pr = 1 + max(R.Fd_pr) / F0;
    R.SF_sp = pp.SF24(1) * pp.Kv24(1) / R.Kv_sp;  R.SF_pr = pp.SF24(2) * pp.Kv24(2) / R.Kv_pr;
    [R.u_pk, i] = max(R.u_max);  R.f_pk = fq(i);
    R.sig_pk = max(R.sig_rim);  R.sf_rim = sf_rim;
    R.f_modes = fm_;  R.F_te = [pp.k_sp, pp.k_pr] * TE;
    P.h(h) = R;
end
P.sig_steady = max(vm_st);
P.m = A.m;  P.J = A.J;  P.zone = A.zone;  P.m_rollers = A.m_rollers;  P.teeth = pp.teeth;  P.m_roller = pp.m_roller;
P.n_dof = 3 * N;
% the study idealisation: modes only
B = planet_model(in, pp, false);
[~, ~, fb, kb] = planet_modes(B, f_cut);
P.base = struct('f', fb, 'kind', {kb}, 'm', B.m, 'J', B.J);
end

function A = planet_model(in, p, built)
% stiffness, mass and load operators of the planet; built = true: the planet as built, false: the study
% idealisation (smeared teeth, rollers over the face, zero clearance, rigid pin)
model = createpde('structural', 'modal-solid');
gm = multicylinder([p.D_or, p.d_root] / 2000, p.b / 1000, 'Void', [true, false]);
model.Geometry = gm;
hgt = (p.d_root - p.D_or) / 2;
r_in = p.D_or / 2000;  r_out = p.d_root / 2000;  b = p.b / 1000;
rho_eq = p.rho * (hgt + p.h_teeth) / hgt;
if built, rho_m = p.rho; else, rho_m = rho_eq; end
structuralProperties(model, 'YoungsModulus', p.E, 'PoissonsRatio', p.nu, 'MassDensity', rho_m);
generateMesh(model, 'Hmax', in.Hmax_planet, 'GeometricOrder', 'quadratic');
FE = assembleFEMatrices(model);
X = model.Mesh.Nodes;  N = size(X, 2);  np = 4 * built;  nd = 3 * N + np;
K = blkdiag(FE.K, sparse(np, np));  M = blkdiag(FE.M, sparse(np, np));
f_bore = nearestFace(gm, [r_in, 0, b / 2]);
f_out = nearestFace(gm, [r_out, 0, b / 2]);
% nodal area weights of the two faces (consistent load of a uniform traction)
Tm = model.Mesh.Elements;
wb = dy_face_weights(X, Tm, findNodes(model.Mesh, 'region', 'Face', f_bore));
wo = dy_face_weights(X, Tm, findNodes(model.Mesh, 'region', 'Face', f_out));
psi = atan2(X(2, :), X(1, :))';  zz = X(3, :)';
dofs = @(i) [i, N + i, 2 * N + i];
I = [];  J = [];  V = [];
    function add(i, kk, nv, vq)
        % spring k (v v') on the node dofs and, for a roller on the pin, the pin dofs (v = [n; -vq])
        dd = dofs(i);  vv = nv(:);
        if nargin > 3, dd = [dd, 3 * N + (1:4)]; vv = [vv; -vq(:)]; end
        Kn = kk * (vv * vv');
        [jj, ii] = meshgrid(dd, dd);
        I = [I; ii(:)];  J = [J; jj(:)];  V = [V; Kn(:)];
    end
% planet mass and polar inertia before the rollers (axial rigid translation and spin vectors; the tooth surface mass
% is isotropic axially and radially, its tangential part carries the polar inertia of the teeth)
ez = [zeros(2 * N, 1); ones(N, 1); zeros(np, 1)];  esp = [-X(2, :)'; X(1, :)'; zeros(N + np, 1)];
A.m = ez' * M * ez;  A.J = esp' * M * esp;
if built
    % teeth as a surface mass on the root circle: radial and axial the tooth mass, tangential its polar inertia
    Ao = sum(wo);  mr = p.teeth.m / Ao;  mt = p.teeth.J / r_out^2 / Ao;
    [Im, Jm, Vv] = deal([]);
    for i = find(wo > 0)'
        er = [cos(psi(i)), sin(psi(i)), 0];  et = [-sin(psi(i)), cos(psi(i)), 0];
        Mi = wo(i) * (mr * (er' * er) + mt * (et' * et) + mr * diag([0 0 1]));
        [jj, ii] = meshgrid(dofs(i), dofs(i));  Im = [Im; ii(:)];  Jm = [Jm; jj(:)];  Vv = [Vv; Mi(:)]; %#ok<AGROW>
    end
    M = M + sparse(Im, Jm, Vv, nd, nd);
    A.m = ez' * M * ez;  A.J = esp' * M * esp;
end
% rollers: the roller length on the bore, the load zone, the roller stiffness at the roller load
if built
    zr = p.z_roll / 1000;  Lr = p.Lwe;  Pd = p.Pd;
else
    zr = [0, b];  Lr = p.b;  Pd = 0;
end
inz = wb > 0 & zz >= zr(1) - 1e-9 & zz <= zr(2) + 1e-9;
wz = wb;
if built, wz(inz) = wb(inz) * (pi * p.D_or * Lr * 1e-6) / sum(wb(inz)); end   % the zone cuts elements: its area exactly
A_roll = pi * p.D_or / p.Z * Lr * 1e-6;               % bore area per roller over the roller length
kr = @(Q) Q.^0.1 * p.Lwe^0.8 / (0.9 * 3.84e-5) * 1e3 / 2;
zone = load_zone(p.F, p.Z, p.Lwe, Pd);
A.zone = zone;
for i = find(inz)'                                    % loaded zone opposite the net mesh force (+x)
    c = -cos(psi(i));
    s = 1 - (1 - c) / (2 * zone.eps);
    if s > 0
        nv = [cos(psi(i)), sin(psi(i)), 0];
        kk = kr(zone.Qmax * s^(10/9)) / A_roll * wz(i);
        if built
            dz = zz(i) - b / 2;
            add(i, kk, nv, [nv(1), nv(2), -nv(2) * dz, nv(1) * dz]);
        else
            add(i, kk, nv);
        end
    end
end
for i = find(wb > 0)', add(i, 1e6 * wb(i) / sum(wb), [0 0 1]); end   % soft axial support
nsup = numel(V);                                     % entries of the bearing support (rollers, axial)
A.m_rollers = [0 0];
if built
    % rolling rollers of the loaded zone: radial m_r / 4, tangential 3 m_r / 8 per roller, over the zone area
    ar = p.m_roller * p.Z / (pi * p.D_or * Lr * 1e-6);
    [Im, Jm, Vv] = deal([]);
    for i = find(inz)'
        c = -cos(psi(i));
        if 1 - (1 - c) / (2 * zone.eps) > 0
            er = [cos(psi(i)), sin(psi(i)), 0];  et = [-sin(psi(i)), cos(psi(i)), 0];
            Mi = wz(i) * ar * (er' * er / 4 + 3 / 8 * (et' * et));
            [jj, ii] = meshgrid(dofs(i), dofs(i));  Im = [Im; ii(:)];  Jm = [Jm; jj(:)];  Vv = [Vv; Mi(:)]; %#ok<AGROW>
            A.m_rollers = A.m_rollers + wz(i) * ar * [1 / 4, 3 / 8];
        end
    end
    % the massless pin: its support stiffness, and a vanishing mass to keep M definite
    M = M + sparse(Im, Jm, Vv, nd, nd) + sparse(3 * N + (1:4), 3 * N + (1:4), [1e-6 1e-6 1e-9 1e-9], nd, nd);
    A.K_pin = p.K_pin;
else
    A.K_pin = zeros(4);
end
ds = [cos(p.alpha), sin(p.alpha), 0];                 % sun patch at -90 deg: tangential +x, towards the centre +y
dr = [cos(p.alpha), -sin(p.alpha), 0];                % ring patch at +90 deg: tangential +x, towards the centre -y
ps = find(wo > 0 & abs(angle(exp(1i * (psi + pi / 2)))) <= p.psi_mesh / 2);
pr = find(wo > 0 & abs(angle(exp(1i * (psi - pi / 2)))) <= p.psi_mesh / 2);
ws = zeros(size(wo));  ws(ps) = wo(ps) / sum(wo(ps));   % patch shares: the springs and loads sum exactly to k and F
wr = zeros(size(wo));  wr(pr) = wo(pr) / sum(wo(pr));
for i = ps', add(i, p.k_sp * ws(i), ds); end
for i = pr', add(i, p.k_pr * wr(i), dr); end
Kp = sparse(nd, nd);
if built, Kp(3 * N + 1:end, 3 * N + 1:end) = p.K_pin; end
A.Kt = K + sparse(I, J, V, nd, nd) + Kp;
% the steady stress needs the planet on its bearing alone: in Kt the mesh springs would carry the static mesh forces
% to ground at their own nodes. The two mesh forces balance the spin; a weak tangential restraint on the bore
% (1e-4 of k_sp in all) takes the free spin and almost no load
nt = numel(V);
for i = find(wb > 0)', add(i, 1e-4 * p.k_sp * wb(i) / sum(wb), [-sin(psi(i)), cos(psi(i)), 0]); end
is = [1:nsup, nt + 1:numel(V)];
A.Kst = K + sparse(I(is), J(is), V(is), nd, nd) + Kp;
% patch operators: delta = sum k w (d . u) and the TE loads (unit TE) with the face asymmetry
As = sparse(1, nd);  Ar = As;  fs = zeros(nd, 1);  fr = fs;  fst = fs;
for i = ps'
    kk = p.k_sp * ws(i);  wf = 1 + p.c_sp * (2 * zz(i) / b - 1);
    As(dofs(i)) = kk * ds;  fs(dofs(i)) = kk * wf * ds;
    fst(dofs(i)) = fst(dofs(i)) + p.Ft / cos(p.alpha) * ws(i) * wf * ds';
end
for i = pr'
    kk = p.k_pr * wr(i);  wf = 1 + p.c_pr * (2 * zz(i) / b - 1);
    Ar(dofs(i)) = kk * dr;  fr(dofs(i)) = kk * wf * dr;
    fst(dofs(i)) = fst(dofs(i)) + p.Ft / cos(p.alpha) * wr(i) * wf * dr';
end
A.M = M;  A.X = X;  A.N = N;  A.Tm = Tm;  A.np = np;
A.As = As;  A.Ar = Ar;  A.fs = fs;  A.fr = fr;  A.fst = fst;
end

function [Vm, w, f, kind] = planet_modes(A, f_cut)
% modes up to f_cut, mass-normalised, and their dominant rigid-body motion
nm = 30;
while true
    [Vm, L2] = eigs(A.Kt, A.M, nm, 'smallestabs');
    [w2, o] = sort(real(diag(L2)));  Vm = Vm(:, o);
    if sqrt(max(w2(end), 0)) / (2 * pi) > f_cut || nm >= 150, break; end
    nm = nm + 30;
end
keep = sqrt(max(w2, 0)) / (2 * pi) <= f_cut;
Vm = Vm(:, keep);  w = sqrt(max(w2(keep), 1));
Vm = Vm ./ sqrt(sum(Vm .* (A.M * Vm), 1));
f = w' / (2 * pi);
X = A.X;  N = A.N;
xc = mean(X, 2);
rb = zeros(3 * N + A.np, 6);
rb(1:N, 1) = 1;  rb(N + 1:2 * N, 2) = 1;  rb(2 * N + 1:3 * N, 3) = 1;
dx = X(1, :)' - xc(1);  dy = X(2, :)' - xc(2);  dz = X(3, :)' - xc(3);
rb(1:3 * N, 4) = [zeros(N, 1); -dz; dy];             % rotation about x
rb(1:3 * N, 5) = [dz; zeros(N, 1); -dx];             % about y
rb(1:3 * N, 6) = [-dy; dx; zeros(N, 1)];             % about z (spin)
pt = (Vm' * A.M * rb).^2 ./ sum(rb .* (A.M * rb), 1);
names = {'x', 'y', 'z', 'rx', 'ry', 'spin'};
[pmax, kmax] = max(pt, [], 2);
kind = names(kmax);  kind(pmax < 0.3) = {'elastic'};
end

function Zn = load_zone(F, Z, Lwe, Pd)
% load zone of the roller bearing (Stribeck-Harris, line contact): Q = Qmax (1 - (1 - cos psi) / (2 eps))^(10/9);
% eps = (1 - Pd / (2 delta_r)) / 2 with delta_r = delta_max + Pd / 2 and delta_max of the most loaded roller (two
% contacts, Palmgren 3.84e-5 Q^0.9 / L^0.8 mm each); Qmax = F / (Z J_r(eps)); Pd = 0: eps 1/2, Qmax = 4.08 F / Z
if Pd <= 0
    Zn = struct('eps', 0.5, 'Qmax', 4.08 * F / Z, 'psi_l', pi / 2, 'Jr', 1 / 4.08, 'delta_r', NaN);
else
    Jr = @(e) integral(@(t) max(1 - (1 - cos(t)) / (2 * e), 0).^(10/9) .* cos(t), -acos(1 - 2 * e), acos(1 - 2 * e)) / (2 * pi);
    dmax = @(e) 2 * 3.84e-5 * (F / (Z * Jr(e)))^0.9 / Lwe^0.8 * 1e-3;     % m
    e = fzero(@(e) e - (1 - Pd / (2 * (dmax(e) + Pd / 2))) / 2, [1e-3, 0.5]);
    Zn = struct('eps', e, 'Qmax', F / (Z * Jr(e)), 'psi_l', acos(1 - 2 * e), 'Jr', Jr(e), 'delta_r', dmax(e) + Pd / 2);
end
Zn.n_loaded = Z * Zn.psi_l / pi;
end
