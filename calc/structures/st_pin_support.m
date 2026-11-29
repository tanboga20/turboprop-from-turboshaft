function Ps = st_pin_support(in, Hmax, z_seat, pattern)
%ST_PIN_SUPPORT  Support stiffness of a planet pin in the carrier, for the planet model of step 3.6.
%   Ps = st_pin_support(in, Hmax, z_seat)
%   Ps = st_pin_support(in, Hmax, z_seat, pattern)
%
%   in = st_inputs (carrier geometry in.carr, AISI 4340 in.st); Hmax [m],
%   mesh size; z_seat = [z1 z2] [m], the planet bearing seat on the pin
%   (the roller length) in carrier coordinates.
%   The carrier of st_carrier3d (cad/step/carrier.stp, quadratic
%   tetrahedra, the shaft end face fixed). Four unit load cases over the
%   seat, in the frame of the planet model at each pin (dy_planet_frf: x
%   tangential, the sense of the pin force at MCT; y radial outward; z = -z
%   of the carrier): the forces F_x and F_y as uniform tractions, the
%   couples M_x and M_y as tractions linear in z. pattern 'single' (the
%   default): pin 1 (at angle 0) alone; 'balanced': all four pins, with the
%   signs + - + - (the pattern of the 2x planetary mesh phasing; no net
%   force, torque or moment on the carrier, so the carrier deforms only
%   locally, as it does at the planet frequencies, where its inertia holds
%   it); the response is that of pin 1.
%   Response: the rigid motion of the pin over the seat (straight-line fit
%   to the pin bore nodes: translation at the seat centre and tilt) minus
%   the rigid motion of the carrier hub (shaft section at z = 150 mm,
%   least-squares rigid fit, carried to the seat centre), i.e. the
%   compliance of the pin, the plates and the posts relative to the hub,
%   which the carrier and propeller inertia hold at the planet frequencies.
%   Output Ps: C (4 x 4 compliance, [t_x t_y theta_x theta_y] per [F_x F_y
%   M_x M_y], m / N and rad / (N m)), K (its inverse, symmetrised),
%   asym (largest relative asymmetry of K before symmetrising),
%   check (applied force and moment of each load case against the unit
%   load, from the boundary triangles, pin 1), n_nodes, Hmax, z_seat,
%   pattern.
%   Source: Phase 3 report, Section 3.6 ("Planet"); the carrier as Section
%   3.5 ("Carrier").

if nargin < 4, pattern = 'single'; end
c = in.carr;
g = fegeometry(in.carrier_step);
m0 = femodel(AnalysisType='structuralStatic', Geometry=g);
m0.MaterialProperties = materialProperties(YoungsModulus=in.st.E, PoissonsRatio=in.st.nu);
m0 = generateMesh(m0, Hmax=Hmax, GeometricOrder='quadratic');
msh = m0.Geometry.Mesh;
N = msh.Nodes;  X = N(1, :)';  Y = N(2, :)';  Z = N(3, :)';
Ps.n_nodes = size(N, 2);  Ps.Hmax = Hmax;  Ps.z_seat = z_seat;  Ps.pattern = pattern;
f_end = nearestFace(g, [0.055 0 0.535]);
ang = (0:3) * pi / 2;
fp = zeros(4, 2);                                     % the two half-cylinder faces of each pin
for k = 1:4
    for s = [-1 1]
        t = ang(k) + s * pi / 2 + 0.3 * s;
        fp(k, (s + 3) / 2) = nearestFace(g, [c.a * cos(ang(k)) + c.r_pin * cos(t), c.a * sin(ang(k)) + c.r_pin * sin(t), 0.056]);
    end
end
if strcmp(pattern, 'balanced'), sk = [1 -1 1 -1]; else, sk = [1 0 0 0]; end
zm = mean(z_seat);  Ls = diff(z_seat);
A = 2 * pi * c.r_pin * Ls;                            % seat area
Iz = 2 * pi * c.r_pin * Ls^3 / 12;                    % integral of (z - zm)^2 over the seat
% unit loads in the planet frame of pin k (x = e_t, y = e_r, z = -z of the carrier): F_x along e_t, F_y along e_r,
% M_x about e_t from a traction e_r (z - zm), M_y about e_r from a traction -e_t (z - zm)
et = @(k) [-sin(ang(k)); cos(ang(k)); 0];  er = @(k) [cos(ang(k)); sin(ang(k)); 0];
cases = {@(r, k) et(k) * ones(size(r.x)) / A, @(r, k) er(k) * ones(size(r.x)) / A, ...
         @(r, k) er(k) * (r.z - zm) / Iz, @(r, k) -et(k) * (r.z - zm) / Iz};
on = @(r) abs(r.z - zm) <= Ls / 2;
Fb = boundary_triangles(msh);
pinb = abs(hypot(X - c.a, Y) - c.r_bore) < 1e-3 & abs(Z - zm) <= Ls / 2;
hub = abs(Z - 0.150) < 0.003 & hypot(X, Y) > 0.0595;
P0 = [c.a; 0; zm];
Ps.C = zeros(4);  Ps.check = zeros(4, 6);
for k = 1:4
    mm = m0;
    mm.FaceBC(f_end) = faceBC(Constraint='fixed');
    for j = find(sk)
        mm.FaceLoad(fp(j, :)) = faceLoad(SurfaceTraction=@(r, ~) sk(j) * cases{k}(r, j) .* on(r));
    end
    R = solve(mm);
    U = [R.Displacement.ux(:), R.Displacement.uy(:), R.Displacement.uz(:)];
    [Fa, Ma] = applied(msh, Fb, fp(1, :), @(r) cases{k}(r, 1) .* on(r), P0');
    Ps.check(k, :) = [Fa(:)', Ma(:)'];
    % hub rigid motion (least squares: u = t + w x (X - Xc)) and its value and rotation at the seat
    Xh = [X(hub), Y(hub), Z(hub)];  Xc = mean(Xh, 1);  d = Xh - Xc;  nh = size(d, 1);
    Bm = zeros(3 * nh, 6);
    Bm(1:3:end, :) = [ones(nh, 1), zeros(nh, 2), zeros(nh, 1), d(:, 3), -d(:, 2)];
    Bm(2:3:end, :) = [zeros(nh, 1), ones(nh, 1), zeros(nh, 1), -d(:, 3), zeros(nh, 1), d(:, 1)];
    Bm(3:3:end, :) = [zeros(nh, 2), ones(nh, 1), d(:, 2), -d(:, 1), zeros(nh, 1)];
    Uh = U(hub, :)';  q = Bm \ Uh(:);
    th = q(4:6);  uh = q(1:3) + cross(th, P0 - Xc');
    % pin: straight-line fit of u_x and u_y over z on the bore nodes
    zz = Z(pinb) - zm;  G = [ones(size(zz)), zz];
    ax = G \ U(pinb, 1);  ay = G \ U(pinb, 2);
    tg = [ax(1); ay(1)] - uh(1:2);                    % global translation x, y relative to the hub
    wg = [-ay(2); ax(2)] - th(1:2);                   % global rotation about x (u_y = -w_x dz) and y (u_x = w_y dz)
    Ps.C(:, k) = [tg(2); tg(1); wg(2); wg(1)];        % planet frame: t_x = t_y,g, t_y = t_x,g, theta_x = w_y,g, theta_y = w_x,g
end
K = inv(Ps.C);
Ps.asym = max(abs(K - K'), [], 'all') / max(abs(diag(K)));
Ps.K = (K + K') / 2;
end

function Fb = boundary_triangles(msh)
% boundary triangles of the tetrahedral mesh (corner nodes), as indices into msh.Nodes
T = double(msh.Elements(1:4, :))';
[u, ~, j] = unique(T(:));
Fb = u(freeBoundary(triangulation(reshape(j, size(T)), msh.Nodes(:, u)')));
end

function [F, M] = applied(msh, Fb, faces, trac, P0)
% force and moment about P0 of a traction over the given faces (boundary triangles of those faces, 7-point rule)
nf = findNodes(msh, 'region', 'Face', faces);
sel = all(ismember(Fb, nf), 2);
T = Fb(sel, :);  Xn = msh.Nodes;
F = zeros(3, 1);  M = zeros(3, 1);
a = [1/3 0.0597158717 0.4701420641 0.4701420641 0.7974269853 0.1012865073 0.1012865073];
b = [1/3 0.4701420641 0.0597158717 0.4701420641 0.1012865073 0.7974269853 0.1012865073];
w = [0.225 0.1323941527 0.1323941527 0.1323941527 0.1259391805 0.1259391805 0.1259391805];
for e = 1:size(T, 1)
    p1 = Xn(:, T(e, 1));  p2 = Xn(:, T(e, 2));  p3 = Xn(:, T(e, 3));
    Ar = norm(cross(p2 - p1, p3 - p1)) / 2;
    for q = 1:7
        x = p1 + a(q) * (p2 - p1) + b(q) * (p3 - p1);
        t = trac(struct('x', x(1), 'y', x(2), 'z', x(3)));
        F = F + w(q) * Ar * t;
        M = M + w(q) * Ar * cross(x - P0(:), t);
    end
end
end
