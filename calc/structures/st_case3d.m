function K = st_case3d(in, L, Hmax, limit_only, h_fillet)
%ST_CASE3D  3-D finite element checks of the planetary case on its CATIA geometry (step 3.5).
%   K = st_case3d(in, L)
%   K = st_case3d(in, L, Hmax)
%   K = st_case3d(in, L, Hmax, true)            limit load only (the mesh convergence check)
%   K = st_case3d(in, L, Hmax, limit_only, h)   element size h [m] on the flange-root fillet
%
%   in = st_inputs; L = loads: R_in, R_out [N] (LD-05 limit radial reactions
%   of the inner and outer propeller bearings, opposite in sign), T_ring_lim,
%   T_ring_mct [N m] (ring reaction torque at LD-01/02 and at maximum
%   continuous torque), W1 [N] (radial reactions of the 1 g propeller weight
%   at the two seats, [in out]), P1 [N] (radial reactions of the 1P moment).
%   The case is cad/step/case.stp (step 3.1: conical nose, R5 cast fillets,
%   30 flange holes), quadratic tetrahedra, A357-T6. The attachment flange
%   face is held either fixed or on springs (the bolted joint opened, step
%   2.8 bound). Seat and ring loads are uniform tractions on their faces.
%   The STEP file splits every bore into two half faces: the seat and ring
%   faces are taken by their geometry (all faces on the bore radius near the
%   pick point) and each load is divided by the meshed area of its faces.
%   The R5 fillet at the flange root is meshed with h (in.h_fillet); its
%   converged stress comes from a submodel driven by these solutions
%   (run_step35, 'conv').
%   Stresses are evaluated at every node except those within in.z_clamp of
%   the held flange face and around the 30 bolt holes (support artefacts:
%   the bolted joint is not modelled, see st_bolts); the largest values in
%   the fillet, around the holes and beyond z = 20 mm are reported too.
%   Cases:
%     seat stiffness: 10 kN radial on each seat (fixed and springs);
%     limit (LD-05 + LD-01 ring torque + 20 kN thrust): von Mises, margins
%       with the casting factor 1.25: yield sy / (1.25 sig), ultimate
%       su / (1.25 x 1.5 sig);
%     fatigue: mean = 1 g weight + 18 kN thrust + MCT ring torque; amplitude
%       = the 1P moment (rotating, so its von Mises stress is the amplitude),
%       fixed flange and on springs; Goodman with the sand-cast fatigue
%       strength and the casting factor;
%     ring seat twist at MCT: tangential displacement over the ring face
%       width, i.e. the helix slope error the case adds to the planet-ring
%       mesh [um over the face width], for the K_Hbeta back-check.
%   Load balance (K.balance, one entry per load case with the fixed flange):
%   F_applied and M_applied, the resultant of the tractions integrated over
%   the boundary triangles of the faces they act on and its moment about the
%   flange face centre; F_intended, the resultant the loads L ask for; and
%   F_section, M_section, the stress resultant of the solution over the
%   cross-section of the case wall at z_cut = 80 mm (r 129.5..137.5 mm,
%   every load acts beyond it), against M_cut, the moment of the applied
%   loads about the centre of that section. K.cover is the share of the
%   full bore that the faces of each seat and of the ring seat cover (1
%   when both halves are loaded).
%   Output K: k_in, k_out [N/m] (fixed, springs), sig_lim [MPa] (fixed,
%   springs) with its location at_lim [r z mm], sig_lim_fillet,
%   sig_lim_holes, sig_lim_z20, n_y, n_u, fatigue (sa, sm, n_f at the worst
%   node; sa_1P at the fillet, fixed and springs), twist_um, n_nodes, m
%   [kg], faces, area [m^2], cover, balance, R_lim for the plots and R_sub
%   (the limit, mean and 1P solutions for the fillet submodel).
%   Source: Phase 3 report, Section 3.5 ("Case").

if nargin < 3 || isempty(Hmax), Hmax = in.Hmax; end
if nargin < 4, limit_only = false; end
if nargin < 5 || isempty(h_fillet), h_fillet = in.h_fillet; end
g = fegeometry(in.case_step);
m0 = femodel(AnalysisType='structuralStatic', Geometry=g);
m0.MaterialProperties = materialProperties(YoungsModulus=in.al.E, PoissonsRatio=in.al.nu);

% faces by their geometry, first on a coarse mesh: the fillet must be known before the real mesh
mc = generateMesh(m0, Hmax=Hmax, GeometricOrder='linear');
fc = case_faces(mc.Geometry.Mesh, g.NumFaces, in);
assert(~isempty(fc.fillet), 'st_case3d: no flange-root fillet face found');
m0 = generateMesh(m0, Hmax=Hmax, Hface={fc.fillet, h_fillet}, GeometricOrder='quadratic');
msh = m0.Geometry.Mesh;
f = case_faces(msh, g.NumFaces, in);
f.fillet = fc.fillet;                                 % (taken on the linear mesh: mid-side nodes may sit off the facets)
f.flange = nearestFace(g, in.pt.flange);
assert(numel(f.seat_in) == 2 && numel(f.seat_out) == 2 && numel(f.ring) == 2, ...
       'st_case3d: %d / %d seat faces and %d ring faces (two half faces each expected)', ...
       numel(f.seat_in), numel(f.seat_out), numel(f.ring));
K.faces = f;
K.n_nodes = size(msh.Nodes, 2);
K.m = volume(msh) * in.al.rho;
N = msh.Nodes;
r = hypot(N(1, :), N(2, :))';  z = N(3, :)';
Fb = boundary_triangles(msh);
K.cover = zeros(1, 3);
[A_in, K.cover(1)] = bore_area(msh, Fb, f.seat_in, in.seat_in(2));
[A_out, K.cover(2)] = bore_area(msh, Fb, f.seat_out, in.seat_out(2));
[A_ring, K.cover(3)] = bore_area(msh, Fb, f.ring, 0.1295);
K.area = [A_in A_out A_ring];
tang = @(region, state, tau) [-tau * region.y ./ hypot(region.x, region.y); tau * region.x ./ hypot(region.x, region.y); 0 * region.x];
tauR = @(T) T / (0.1295 * A_ring);                    % ring seat shear stress [Pa] for the torque T
ring = @(T) {f.ring, @(rg, st) tang(rg, st, tauR(T))};

% nodes that are evaluated, and the regions reported on their own
fl = in.fillet;
on_fillet = abs(hypot(r - fl.r_c, z - fl.z_c) - fl.R) < 1.5e-3 & r < fl.r_c + 1e-4 & z < fl.z_c + 1e-4;
holes = false(size(z));
rp = in.bolt.pcd / 2e3;
for t = (0:in.bolt.n - 1) * 2 * pi / in.bolt.n
    holes = holes | (hypot(N(1, :)' - rp * cos(t), N(2, :)' - rp * sin(t)) < in.bolt.dh / 2e3 + 0.002 & z < 0.0125);
end
ok = z > in.z_clamp & ~holes;
z_cut = 0.080;                                        % m, section of the plain case wall (r 129.5..137.5) for the balance
K.balance = struct('name', {}, 'F_applied', {}, 'M_applied', {}, 'F_intended', {}, 'F_section', {}, 'M_section', {}, ...
                   'M_cut', {});

    function R = run(support, loads, name, F_int)
        % solve one load case; with the fixed flange and a name, record its load balance
        mm = m0;
        if strcmp(support, 'fixed')
            mm.FaceBC(f.flange) = faceBC(Constraint='fixed');
        else
            mm.FaceLoad(f.flange) = faceLoad(TranslationalStiffness=in.k_joint * [1; 1; 1]);
            % rigid-body rotation about z is free on springs only through shear: the springs act in all three directions
        end
        for q = 1:size(loads, 1)
            mm.FaceLoad(loads{q, 1}) = faceLoad(SurfaceTraction=loads{q, 2});
        end
        R = solve(mm);
        if strcmp(support, 'fixed') && nargin > 2
            [Fa, Ma] = applied(loads);
            [Fs, Ms] = section_resultant(R, z_cut, 0.1295, 0.1375);
            K.balance(end + 1) = struct('name', name, 'F_applied', Fa, 'M_applied', Ma, 'F_intended', F_int, ...
                                        'F_section', Fs, 'M_section', Ms, 'M_cut', Ma + z_cut * [Fa(2), -Fa(1), 0]);
        end
    end

    function [F, M] = applied(loads)
        % resultant [N] and moment about the flange face centre [N m] of the tractions, integrated over the
        % boundary triangles of their faces (centroid rule; the tractions are uniform or linear in x, y)
        F = zeros(1, 3);  M = zeros(1, 3);
        for q = 1:size(loads, 1)
            nd = findNodes(msh, 'region', 'Face', loads{q, 1});
            sel = all(ismember(Fb, nd), 2);
            P1 = N(:, Fb(sel, 1));  P2 = N(:, Fb(sel, 2));  P3 = N(:, Fb(sel, 3));
            a = 0.5 * vecnorm(cross(P2 - P1, P3 - P1));
            c = (P1 + P2 + P3) / 3;
            if isnumeric(loads{q, 2})
                t = loads{q, 2}(:) .* ones(3, numel(a));
            else
                t = loads{q, 2}(struct('x', c(1, :), 'y', c(2, :), 'z', c(3, :)), []);
            end
            F = F + (t * a')';
            M = M + sum(cross(c, t .* a), 2)';
        end
    end

% seat stiffness, both supports
sup = {'fixed', 'springs'};
fs = {f.seat_in, f.seat_out};  As = [A_in A_out];  nm = {'stiffness, inner seat', 'stiffness, outer seat'};
for s = 1:2 * ~limit_only
    for j = 1:2
        R = run(sup{s}, {fs{j}, [0; -1e4 / As(j); 0]}, nm{j}, [0 -1e4 0]);
        n = findNodes(msh, 'region', 'Face', fs{j});
        kk(s, j) = 1e4 / abs(mean(R.Displacement.uy(n))); %#ok<AGROW>
    end
end
if ~limit_only, K.k_in = kk(:, 1)';  K.k_out = kk(:, 2)'; end

% limit load
lim = [{f.seat_in, [0; L.R_in / A_in; 0]; f.seat_out, [0; L.R_out / A_out; in.F_ax / A_out]}; ring(L.T_ring_lim)];
for s = 1:2
    R = run(sup{s}, lim, 'limit', [0, L.R_in + L.R_out, in.F_ax]);
    vm = R.VonMisesStress / 1e6;
    [K.sig_lim(s), i] = max(vm .* ok);
    K.at_lim(s, :) = [r(i) z(i)] * 1e3;
    K.at_lim_th(s) = atan2(N(2, i), N(1, i));       % azimuth of the peak [rad]
    K.sig_lim_fillet(s) = max(vm(on_fillet & ok));
    K.sig_lim_holes(s) = max(vm(holes & z > in.z_clamp));
    K.sig_lim_z20(s) = max(vm(z > 0.020));
    if s == 1, K.R_lim = R; else, R_lim_springs = R; end
end
K.allow = min(in.al.sy / in.k_cast, in.al.su / (1.5 * in.k_cast));
K.n_y = in.al.sy ./ (in.k_cast * K.sig_lim);
K.n_u = in.al.su ./ (1.5 * in.k_cast * K.sig_lim);
if limit_only, return, end

% steel seat liners shrunk into the propeller bearing bores: the cold (-40 degC) contact pressure of
% st_liners on both seats (both half faces of each bore), alone and with the limit load (fixed flange)
if isfield(L, 'p_liner')
    pl = {f.seat_in, L.p_liner(1); f.seat_out, L.p_liner(2)};
    near = r < 0.115 & ((z > 0.118 & z < 0.175) | (z > 0.398));   % bosses of the two seats
    mm = m0;  mm.FaceBC(f.flange) = faceBC(Constraint='fixed');
    for q = 1:2, mm.FaceLoad(pl{q, 1}) = faceLoad(Pressure=pl{q, 2} * 1e6); end
    Rp = solve(mm);
    [K.sig_liner, i] = max(Rp.VonMisesStress .* near / 1e6);
    K.at_liner = [r(i) z(i)] * 1e3;
    mm = m0;  mm.FaceBC(f.flange) = faceBC(Constraint='fixed');
    for q = 3:size(lim, 1), mm.FaceLoad(lim{q, 1}) = faceLoad(SurfaceTraction=lim{q, 2}); end
    for q = 1:2, mm.FaceLoad(pl{q, 1}) = faceLoad(SurfaceTraction=@(rg, st) liner_tr(rg, pl{q, 2} * 1e6, lim{q, 2})); end
    Rpl = solve(mm);
    K.sig_liner_lim = max(Rpl.VonMisesStress .* near / 1e6);
    K.n_liner = in.al.sy ./ (in.k_cast * [K.sig_liner K.sig_liner_lim]);
end

% fatigue: mean (fixed flange) and 1P amplitude (fixed flange and springs)
mean_ld = [{f.seat_in, [0; L.W1(1) / A_in; 0]; f.seat_out, [0; L.W1(2) / A_out; in.thrust / A_out]}; ring(L.T_ring_mct)];
Rm = run('fixed', mean_ld, 'fatigue mean', [0, sum(L.W1), in.thrust]);
amp = {f.seat_in, [0; L.P1(1) / A_in; 0]; f.seat_out, [0; L.P1(2) / A_out; 0]};
Ra = run('fixed', amp, '1P moment', [0 sum(L.P1) 0]);
Ras = run('springs', amp);
sm = Rm.VonMisesStress / 1e6;  sa = Ra.VonMisesStress / 1e6;  sas = Ras.VonMisesStress / 1e6;
nf = 1 ./ (in.k_cast * (sa / in.al.sf + sm / in.al.su));
nf(~ok) = Inf;
[K.fatigue.n_f, i] = min(nf);
K.fatigue.sa = sa(i);  K.fatigue.sm = sm(i);  K.fatigue.node_z = z(i) * 1e3;  K.fatigue.node_r = r(i) * 1e3;
K.fatigue.sa_max = max(sa(ok));
K.fatigue.sa_1P = [max(sa(on_fillet & ok)), max(sas(on_fillet & ok))];   % 1P amplitude at the fillet, fixed / springs
K.fatigue.sa_1P_max = [max(sa(ok)), max(sas(ok))];                       % largest anywhere evaluated, fixed / springs
% the solutions that drive the fillet submodel (not saved)
K.R_sub = struct('lim_fixed', K.R_lim, 'lim_springs', R_lim_springs, 'mean', Rm, 'amp', Ra, 'amp_springs', Ras);

% ring seat twist at MCT torque (fixed flange): tangential displacement at the two ends of the ring face
Rt = run('fixed', ring(L.T_ring_mct), 'ring torque MCT', [0 0 0]);
nr = findNodes(msh, 'region', 'Face', f.ring);
P = N(:, nr);  th = atan2(P(2, :), P(1, :));
ut = -Rt.Displacement.ux(nr)' .* sin(th) + Rt.Displacement.uy(nr)' .* cos(th);
zr = P(3, :);
z_mid = mean(in.ring_z);  bw = 0.070;                 % ring face width 70 mm centred on the seat
e1 = abs(zr - (z_mid - bw / 2)) < 0.004;  e2 = abs(zr - (z_mid + bw / 2)) < 0.004;
K.twist_um = abs(mean(ut(e2)) - mean(ut(e1))) * 1e6;
K.ut_mean_um = mean(ut) * 1e6;
end

function f = case_faces(msh, nF, in)
% faces of the case by the position of their nodes: the two propeller bearing seat bores and the ring seat
% bore (every face on the bore radius near the pick point's z: both half faces) and the flange-root fillet
N = msh.Nodes;
f = struct('seat_in', [], 'seat_out', [], 'ring', [], 'fillet', []);
fl = in.fillet;
tol = 6e-4;                                           % m: the imported STEP geometry is faceted, so the nodes of a
                                                      % curved face lie up to about 0.3 mm inside the true surface
for k = 1:nF
    X = N(:, findNodes(msh, 'region', 'Face', k));
    r = hypot(X(1, :), X(2, :));  z = X(3, :);
    on = @(r0, z0, dz) all(abs(r - r0) < tol) && all(abs(z - z0) < dz);
    if on(in.seat_in(2), in.pt.seat_in(3), 0.030), f.seat_in(end + 1) = k; end
    if on(in.seat_out(2), in.pt.seat_out(3), 0.030), f.seat_out(end + 1) = k; end
    if on(0.1295, mean(in.ring_z), diff(in.ring_z) / 2 + 0.002), f.ring(end + 1) = k; end
    if all(abs(hypot(r - fl.r_c, z - fl.z_c) - fl.R) < tol) && all(r < fl.r_c + tol) && all(z < fl.z_c + tol)
        f.fillet(end + 1) = k;                        % the torus quarter of the fillet (both half faces)
    end
end
end

function [F, M] = section_resultant(R, zc, r1, r2)
% stress resultant over the annular section z = zc, r1..r2 [m] (5 Gauss points through the wall, 720 round it):
% the force [N] and the moment about (0, 0, zc) [N m] of the loads beyond the cut that the section carries
xg = [-0.9061798459, -0.5384693101, 0, 0.5384693101, 0.9061798459];
wg = [0.2369268851, 0.4786286705, 0.5688888889, 0.4786286705, 0.2369268851];
nt = 720;
[TH, RR] = meshgrid((0.5:nt - 0.5) * 2 * pi / nt, (r1 + r2) / 2 + (r2 - r1) / 2 * xg);
w = reshape(repmat((r2 - r1) / 2 * wg(:), 1, nt) .* RR * 2 * pi / nt, [], 1);
x = reshape(RR .* cos(TH), [], 1);  y = reshape(RR .* sin(TH), [], 1);
s = interpolateStress(R, x, y, zc * ones(size(x)));
sxz = s.sxz(:);  syz = s.syz(:);  szz = s.szz(:);
out = isnan(szz) | isnan(sxz) | isnan(syz);           % a point just outside the faceted wall (none expected)
w(out) = 0;  sxz(out) = 0;  syz(out) = 0;  szz(out) = 0;
F = [sum(sxz .* w), sum(syz .* w), sum(szz .* w)];
M = [sum(y .* szz .* w), -sum(x .* szz .* w), sum((x .* syz - y .* sxz) .* w)];
end

function Fb = boundary_triangles(msh)
% boundary triangles of the tetrahedral mesh (corner nodes), as indices into msh.Nodes
T = double(msh.Elements(1:4, :))';
[u, ~, j] = unique(T(:));
Fb = u(freeBoundary(triangulation(reshape(j, size(T)), msh.Nodes(:, u)')));
end

function [A, cover] = bore_area(msh, Fb, faces, r0)
% meshed area of a set of bore faces [m^2] and the share of the full bore 2 pi r0 (z2 - z1) it covers
nd = findNodes(msh, 'region', 'Face', faces);
sel = all(ismember(Fb, nd), 2);
X = msh.Nodes;
P1 = X(:, Fb(sel, 1));  P2 = X(:, Fb(sel, 2));  P3 = X(:, Fb(sel, 3));
A = sum(0.5 * vecnorm(cross(P2 - P1, P3 - P1)));
cover = A / (2 * pi * r0 * (max(X(3, nd)) - min(X(3, nd))));
end

function t = liner_tr(region, p, tr0)
% outward radial pressure p on a bore face plus the uniform traction tr0 of the bearing load
r = hypot(region.x, region.y);
t = [p * region.x ./ r + tr0(1); p * region.y ./ r + tr0(2); 0 * region.x + tr0(3)];
end
