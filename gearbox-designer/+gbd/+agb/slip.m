function s = slip(M, D)
%SLIP Whether friction holds the accessory gearbox in its place on the reducer.
%   s = gbd.agb.slip(M, D): M the bolts of gbd.cad.agb.mount (bolts, R, R_boss, grip, thread, d,
%   hole, class, As, Rp02, F, m_kg, arm_mm), D the load across them, a struct with
%     F_R, T    the force of the teeth on the box [N] and the torque it takes [N·m], both at
%               their limit value;  xy, the axis they act about;  a_R, how far from the joint [mm]
%     cg        the centre of mass of the box with its accessories [x y]
%     cast      what the housing stands (gbd.agb.boss), that of A357 when it is left out
%
%   Clamping force of a bolt at its lowest
%     F_M       gbd.calc.bolt.preload with the defaults of the bolt calculator (gbd.calc.bolt.
%               spec: nu, friction class, alpha_A);  F_Mmin = F_M/alpha_A
%     F_Z       what settling takes away, f_Z/(delta_S + delta_P): Springer Handbook of
%               Mechanical Engineering (2021), 15.2.3, p. 531, (15.40), f_Z of Table 15.18 for one
%               thread, one head and one joint (rule joint_settling). delta_S (15.24)-(15.29) with
%               the shank at d over the whole grip, delta_P (15.31)-(15.37) for a screwed-in bolt
%               (w = 2) in a column as wide as the wider of foot and boss. A foot twice as wide
%               would raise F_Z by 5 % and lower F_0 by 1 %
%     F_0       F_Mmin - F_Z of the bolt that keeps least
%   Load of a bolt in flight, rule g_flight in every direction, the teeth with their limit force,
%   everything in the worst direction and on the same bolt
%     Q         across: (F_R + W)/n + M_z r_max/sum(r^2), M_z the torque and the way of both
%               forces from the middle of the bolts
%     F_A       along: F g_flight/g_vertical of the mass, and the tilt F_R a_R of the teeth
%   The gearbox is warm in flight and its housing has grown more than the bolts: what this adds
%   to the clamping force is left out. The cold start, which takes from it, is not calculated.
%   Safety (NASA-STD-5020B, A.10, (86); the clamping force falls by all of F_A)
%     S = mu F_0/(Q + mu F_A)   the factor on the load at which the bolt slips, mu of the rule
%                               joint_friction (the same standard, 4.4.6)
%   In a crash friction does not count (4.4.6 a): then the bolts carry the force across as well,
%     S_cut = Rp0.2 As/sqrt(F^2 + 3 Qc^2),  Qc = m g g_vertical/n + its torque about the middle
%
%   s has the fields F_M, alphaA, F_Mmin, f_Z [mm], dS, dP [mm/N], E_S, E_P, F_Z, F_0, grip and D_A of
%   that bolt, W, n, r_max, sum_r2, e_R, e_m, M_z, Q, c_b, F_Am, F_AR, F_A, mu, S, S_min, Qc, S_cut, S_cut_min.

r = gbd.agb.rules();
g = 9.80665;
C = preset(D);
[T, Fr] = gbd.calc.bolt.tables();
row = T(T.size == string(M.thread), :);
t = gbd.calc.bolt.thread(M.d, row.P);
mu = Fr.mu_lo(Fr.class == string(C.friction_class));
p = gbd.calc.bolt.preload(t, M.Rp02, C.nu, mu, mu, (row.dw_min + M.hole) / 2);
s = struct('F_M', p.F_M, 'alphaA', C.alphaA, 'F_Mmin', p.F_M / C.alphaA, 'f_Z', r.joint_settling / 1000);

% ---- settling, for every bolt
E_P = C.E_P;
d_a = 2 * max(M.R(:).', M.R_boss);
dS = 4 / (pi * C.E_S) * (0.5 / M.d + M.grip / M.d^2 + 0.5 * M.d / t.d3^2) + 4 * 0.33 / (pi * E_P * M.d);
dP = arrayfun(@(l, a) plates(l, a, row.dw_min, M.hole, E_P), M.grip, d_a);
[loss, k] = max(s.f_Z ./ (dS + dP));
[s.dS, s.dP, s.E_S, s.E_P, s.F_Z] = deal(dS(k), dP(k), C.E_S, E_P, loss);
[s.F_0, s.grip, s.D_A] = deal(s.F_Mmin - loss, M.grip(k), d_a(k));

% ---- the load in flight
mid = mean(M.bolts, 1);
v = M.bolts - mid;
R = hypot(v(:, 1), v(:, 2));
s.n = numel(R);
s.W = M.m_kg * g * r.g_flight;
s.r_max = max(R);
s.sum_r2 = sum(R.^2);
s.e_R = norm(D.xy - mid);
s.e_m = norm(D.cg - mid);
s.M_z = abs(D.T) + (D.F_R * s.e_R + s.W * s.e_m) / 1000;
s.Q = (D.F_R + s.W) / s.n + 1000 * s.M_z * s.r_max / s.sum_r2;
s.c_b = tilting(v);
s.F_Am = M.F * r.g_flight / r.g_vertical;
s.F_AR = D.F_R * D.a_R * s.c_b;
s.F_A = s.F_Am + s.F_AR;
s.mu = r.joint_friction;
s.S = s.mu * max(s.F_0, 0) / (s.Q + s.mu * s.F_A);
s.S_min = C.SH;

% ---- the crash
Wc = M.m_kg * g * r.g_vertical;
s.Qc = Wc / s.n + Wc * s.e_m * s.r_max / s.sum_r2;
s.S_cut = M.Rp02 * M.As / hypot(M.F, sqrt(3) * s.Qc);
s.S_cut_min = 1;
end

function c = tilting(v)
% The largest pull in a bolt for a tilting moment of 1 N·mm about the middle of the group, over
% all its directions. About the main axes A, with I the sums of the squares, the pull of bolt i is
% u*w_i with w_i = (v_i A)/I; no direction u gives more than the length of w_i.
[A, U] = eig(v.' * v);
c = max(vecnorm((v * A) ./ max(diag(U).', 1e-9), 2, 2));
end

function d = plates(l, D_A, dw, dh, E)
% The resilience of the metal a screwed-in bolt clamps: a cone, and a sleeve where the column
% is too thin for it.
y = max(D_A / dw, 1);
q = 0.348 + 0.013 * log(l / dw) + 0.193 * log(y);
lV = min(max(D_A - dw, 0) / (2 * q), l);    % height of the cone, w = 2: at most the whole grip
lH = l - lV;
d = log((dw + dh) * (dw + 2 * lV * q - dh) / ((dw - dh) * (dw + 2 * lV * q + dh))) / (E * pi * dh * q) + ...
    4 * lH / (E * pi * (max(D_A, dw)^2 - dh^2));
end

function C = preset(D)
% What the bolt calculator starts with, and the moduli of the bolts and the housing.
persistent kept
if isempty(kept)
    kept = struct();
    for f = gbd.calc.bolt.spec().inputs
        kept.(f.id) = f.default;
    end
    kept.E_S = gbd.cad.grade('4340').E_MPa;
end
C = kept;
if isfield(D, 'cast')
    C.E_P = D.cast.E;
else
    C.E_P = gbd.agb.boss().E;
end
end
