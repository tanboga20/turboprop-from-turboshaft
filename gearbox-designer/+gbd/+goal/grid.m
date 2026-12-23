function G = grid(in, st, opt)
%GRID Every module and face width of many stages at once: what passes, and what it weighs and loses.
%   G = gbd.goal.grid(in, st)
%   G = gbd.goal.grid(in, st, opt)
%
%   in are the legacy-form inputs and st the stage sets, a struct of columns (nx1):
%     kind    'parallel' or 'planetary' (one text for all)
%     z1, z2, beta   of parallel stages: the teeth and the helix angle [deg] (one number)
%     zs, zp, zr, N, gap   of planetary stages (gbd.arch.stage.planetarySets)
%     T, n    the torque [N·m] and speed [rpm] of the pinion or sun, as the stage is sized
%     share   T times share is the torque at the maximum continuous power
%     paths   how many alike stages work side by side (2 in M3), one number
%     pinions, gears   how many pinions and gears of a parallel stage turn
%     shafts  (optional, 1xq) the shafts of a parallel stage whose loads follow from it alone:
%             name ('d_in', 'd_mid'), gear ('d1' or 'd2', the gear it carries), T and n (nx1)
%   opt has the fields, each optional: modules (in.modules), widths (gbd.arch.stage.widths),
%   KHb (in.f.KHb), v_max (Inf) [m/s], Ra (0.3) [µm], T_oil (115) [°C] and oil ('mil23699'),
%   the last three as gbd.calc.efficiency.designLosses takes them.
%   G has mn and psi (1xm: the variants, by module within each width) and, nxm each,
%     ok      the stage passes the criteria of the search with this variant: the ratings of
%             its gears (legacy iso6336_lite), the post gap, the life and static safety of
%             roller planet bearings and the pitch line speed. A tolerance of 1e-9 keeps a
%             stage on its limit; gbd.arch.stage.variant decides when the variant is opened.
%             The film, pressure and temperature of plain planet bearings are not checked,
%             nor is the life of roller ones with tilt, clearance and oil (L_nm of
%             gbd.arch.stage.rollerLife), which takes a millisecond each: opening shows them
%     b       face width [mm]
%     mass    the mass of its gears, planet bearings and carrier [kg] (legacy rgb_mass)
%     loss    what its meshes, planet bearings and turning gears lose at the maximum
%             continuous power [W] (gbd.calc.efficiency); the film of plain planet bearings
%             is left out; with the main bearings of the shafts given in st
%     k       load reserve: how many times the torque can grow until its first tooth or
%             planet bearing criterion fails (gbd.goal.reserve); L_nm can only lower it
%     L10     life of one planet bearing over the duty [h] by ISO 281, L_nm left out; Inf
%             without roller bearings
%   and the dimensions [mm] gbd.goal.bound needs: D, the largest diameter (the tip circle of
%   the gear, the outside of the ring), da1, da2 and a of parallel stages, t_c, the plate of
%   the carrier, and ds, the sun, of planetary ones, d_in and d_mid of the shafts given.
%   The relations are those of the legacy functions and of gbd.calc.efficiency written for
%   arrays; GoalMeasureTest compares each of them with the original.

if nargin < 3
    opt = struct();
end
opt = filled(opt, struct('modules', in.modules, 'widths', gbd.arch.stage.widths(), 'KHb', in.f.KHb, ...
    'v_max', Inf, 'Ra', 0.3, 'T_oil', 115, 'oil', 'mil23699'));
[mn, psi] = ndgrid(opt.modules, opt.widths);
[mn, psi] = deal(reshape(mn, 1, []), reshape(psi, 1, []));
f = in.f;
f.KHb = opt.KHb;
oil = gbd.calc.shared.oil(opt.oil, opt.T_oil);
E = struct('eta', oil.eta, 'nu', oil.nu, 'Ra', opt.Ra);
if strcmp(st.kind, 'parallel')
    G = parallel(in, f, st, mn, psi, E);
else
    G = planetary(in, f, st, mn, psi, E);
end
G.ok = G.ok & G.v <= opt.v_max;
[G.mn, G.psi] = deal(mn, psi);
end

function s = filled(s, default)
for f = reshape(fieldnames(default), 1, [])
    if ~isfield(s, f{1}) || isempty(s.(f{1}))
        s.(f{1}) = default.(f{1});
    end
end
end

% ---------------------------------------------------------------- the stages

function G = parallel(in, f, st, mn, psi, E)
% Legacy size_stage1 at every variant.
beta = deg2rad(st.beta);
d1 = st.z1 .* mn / cos(beta);
b = ceil(psi .* d1);
g = geometry(st.z1, st.z2, mn, beta, b, false, in.alpha_n);
r = rating(g, st.T, st.n, f, 1, 1);
k = reserveOf(r, in, f, 1, 1, false);
G.ok = k >= 1 - 1e-9;
[G.b, G.k, G.v] = deal(b, k, r.v);
rho = in.rho_steel * pi / 4;
G.mass = rho * b .* (st.pinions * 0.75 * g.d1.^2 + st.gears * 0.45 * g.d2.^2);
G.loss = st.paths * meshLoss(g, st.T .* st.share, st.n, E) ...
    + st.pinions * windage(g.d1, b, st.n, E) + st.gears * windage(g.d2, b, st.n .* st.z1 ./ st.z2, E);
if isfield(st, 'shafts')                    % the shafts whose loads this stage alone gives
    F = struct('Ft', r.Ft, 'Fr', r.Ft * tan(g.at), 'Fa', r.Ft * tan(beta), 'rg', []);
    for s = st.shafts
        F.rg = g.(s.gear) / 2;
        x = gbd.goal.gearShafts(in, F, b + in.span1_extra, s.T, s.n, st.share, E);
        G.(s.name) = x.d;
        G.loss = G.loss + x.loss;
        G.ok = G.ok & isfinite(x.d);
    end
end
G.L10 = Inf(size(b));
[G.da1, G.da2, G.a, G.D] = deal(g.da1, g.da2, g.a, g.da2);
end

function G = planetary(in, f, st, mn, psi, E)
% Legacy planet_stage and planet_bearing at every variant.
[zs, zp, zr, N] = deal(st.zs, st.zp, st.zr, st.N);
[~, j] = ismember(N, in.N_list);
kg = reshape(in.Kgam(j), size(N));
[ds, dp] = deal(zs .* mn, zp .* mn);
b = ceil(psi .* min(ds, dp));
n_c = st.n ./ (1 + zr ./ zs);
n_s_rel = st.n - n_c;
n_p_rel = n_s_rel .* zs ./ zp;
Tp = st.T ./ N .* zp ./ zs;

% sun and planet: gear 1 is the smaller one
first = zs <= zp;
z1 = min(zs, zp);
z2 = max(zs, zp);
T1 = Tp;
T1(first) = st.T(first) ./ N(first);
n1 = n_p_rel;
n1(first) = n_s_rel(first);
YM1 = in.YM_planet * ones(size(zs));
YM1(first) = f.YM1;
YM2 = f.YM2 * ones(size(zs));
YM2(first) = in.YM_planet;
f.Kgam = kg;
sp = geometry(z1, z2, mn, 0, b, false, in.alpha_n);
r1 = rating(sp, T1, n1, f, YM1, YM2);
k = reserveOf(r1, in, f, YM1, YM2, false);
% planet and ring
fr = f;
[fr.sHlim2, fr.sFlim2] = deal(in.ring_sHlim, in.ring_sFlim);
pr = geometry(zp, zr, mn, 0, b, true, in.alpha_n);
r2 = rating(pr, Tp, n_p_rel, fr, in.YM_planet, f.YM2);
k = min(k, reserveOf(r2, in, fr, in.YM_planet, f.YM2, true));

% the planet bearing
Ft = 2000 * st.T ./ N .* kg ./ ds;
D_or = dp - 2.5 * mn - 2 * in.rim * mn;
D_w = in.brg_Dw_ratio * D_or;
D_pw = D_or - D_w;
Z = floor(pi * D_pw ./ (in.brg_pitch * D_w));
L_w = in.brg_Lw_ratio * b;
rho = in.rho_steel * pi / 4;
m_gear = rho * (dp.^2 - D_or.^2) .* b;
F_gear = 2 * Ft;
if gbd.arch.stage.isPlain(in)
    m_planet = m_gear;                      % the largest bore leaves the lightest planet
    d_pin = 0.6 * D_or;                     % and the smallest pin the lightest carrier
    P_brg = 0;
    G.L10 = Inf(size(b));
else
    m_planet = m_gear + Z * rho .* D_w.^2 .* L_w;
    d_pin = D_pw - D_w;
    F_c = m_planet .* (ds + dp) / 2 / 1000 .* (n_c * 2 * pi / 60).^2;
    C = 1.1 * 88 * L_w.^(7/9) .* Z.^(3/4) .* D_w.^(29/27);
    C0 = 44 * (1 - D_w ./ D_pw) .* Z .* L_w .* D_w;
    damage = 0;
    for j = 1:size(in.mission, 1)
        damage = damage + in.mission(j, 1) * (hypot(F_gear * in.mission(j, 2), F_c) ./ C).^(10/3);
    end
    G.L10 = 1 ./ (damage .* (60 * n_p_rel) / 1e6);
    k = min(k, gbd.goal.reserve('bearing', F_gear, F_c, C, C0, n_p_rel, in));
    P1 = hypot(st.share .* F_gear ./ kg, F_c);
    M = 1e-7 * 2 * max(E.nu * abs(n_p_rel), 2000).^(2/3) .* D_pw.^3 + 0.0003 * P1 .* D_pw;
    P_brg = N .* M / 1000 .* abs(n_p_rel) * 2 * pi / 60;
end
gap = mn .* st.gap;
G.ok = k >= 1 - 1e-9 & gap >= in.post_gap_min * (1 - 1e-9);
[G.b, G.k, G.v] = deal(b, k, r1.v);
G.D = zr .* mn + 2.5 * mn + 7 * mn;
G.t_c = 0.25 * b;
d_c = ds + 2 * dp;
G.mass = rho * 0.7 * ds.^2 .* b + N .* m_planet + 1.3 * rho * (G.D.^2 - (zr .* mn - 2 * mn).^2) .* b ...
    + 2 * rho * d_c.^2 .* G.t_c * 0.55 + N .* rho .* (d_pin.^2 - (0.5 * d_pin).^2) .* (b + 2 * G.t_c);
G.loss = N .* (meshLoss(sp, T1 .* st.share, n1, E) + meshLoss(pr, Tp .* st.share, n_p_rel, E)) + P_brg ...
    + windage(ds, b, st.n, E) + N .* windage(dp, b, n_c - n_p_rel, E) + windage(d_c, b + 2 * G.t_c, n_c, E);
G.ds = ds;
end

% ---------------------------------------------------------------- the relations

function g = geometry(z1, z2, mn, beta, b, internal, alpha_n_deg)
% Legacy gear_geometry.
g.at = atan(tan(deg2rad(alpha_n_deg)) / cos(beta));
mt = mn / cos(beta);
[g.d1, g.d2] = deal(z1 .* mt, z2 .* mt);
[db1, db2] = deal(g.d1 * cos(g.at), g.d2 * cos(g.at));
g.da1 = g.d1 + 2 * mn;
if internal
    g.da2 = g.d2 - 2 * mn;
    g.a = (g.d2 - g.d1) / 2;
    path = sqrt((g.da1 / 2).^2 - (db1 / 2).^2) - sqrt((g.da2 / 2).^2 - (db2 / 2).^2) + g.a * sin(g.at);
else
    g.da2 = g.d2 + 2 * mn;
    g.a = (g.d1 + g.d2) / 2;
    path = sqrt((g.da1 / 2).^2 - (db1 / 2).^2) + sqrt((g.da2 / 2).^2 - (db2 / 2).^2) - g.a * sin(g.at);
end
g.ea = path ./ (pi * mt * cos(g.at));
g.eb = b * sin(beta) ./ (pi * mn);
g.bb = atan(tan(beta) * cos(g.at));
[g.t1, g.t2] = deal(sqrt(g.da1.^2 ./ db1.^2 - 1), sqrt(g.da2.^2 ./ db2.^2 - 1));
[g.z1, g.z2, g.mn, g.b, g.beta, g.internal] = deal(z1, z2, mn, b, beta, internal);
end

function r = rating(g, T1, n1, f, YM1, YM2)
% Legacy iso6336_lite: the stresses times the single pair factors, and the root safeties.
u = g.z2 ./ g.z1;
r.Ft = 2000 * T1 ./ g.d1;
r.v = pi * g.d1 .* n1 / 60000;
Z_H = sqrt(2 * cos(g.bb) / (cos(g.at)^2 * tan(g.at)));
Z_beta = 1 / sqrt(cos(g.beta));
Z_eps = sqrt((4 - g.ea) / 3 .* (1 - min(g.eb, 1)) + min(g.eb, 1) ./ g.ea);
sgn = 1 - 2 * g.internal;
sigma_H = Z_H * f.ZE * Z_eps * Z_beta .* sqrt(r.Ft ./ (g.d1 .* g.b) .* (u + sgn) ./ u) ...
    .* sqrt(f.KA * f.Kgam * f.Kv * f.KHb * f.KHa);
[Z_B, Z_D] = deal(1);
if ~g.internal
    z = 1;
    if isfield(f, 'fZCa')
        z = sqrt(f.fZCa);
    end
    M1 = tan(g.at) ./ sqrt((g.t1 - 2 * pi ./ g.z1) .* (g.t2 - (g.ea - 1) * 2 * pi ./ g.z2));
    M2 = tan(g.at) ./ sqrt((g.t2 - 2 * pi ./ g.z2) .* (g.t1 - (g.ea - 1) * 2 * pi ./ g.z1));
    e = min(g.eb, 1);
    Z_B = max(M1, 1) + e .* (z - max(M1, 1));
    Z_D = max(M2, 1) + e .* (z - max(M2, 1));
end
r.S_H1 = f.sHlim1 * f.ZNT * f.ZLvR ./ (Z_B .* sigma_H);
r.S_H2 = f.sHlim2 * f.ZNT * f.ZLvR ./ (Z_D .* sigma_H);
x = g.b ./ (2.25 * g.mn);
K_F = f.KA * f.Kgam * f.Kv .* f.KHb .^ (x.^2 ./ (1 + x + x.^2)) * f.KHa;
Y_eps = 0.25 + 0.75 * cos(g.bb)^2 ./ g.ea;
bc = min(g.beta, deg2rad(30));
Y_beta = (1 - min(g.eb, 1) * rad2deg(bc) / 120) / cos(bc)^3;
zn = @(z) z / (cos(g.bb)^2 * cos(g.beta));
z2 = g.z2;
if g.internal
    z2 = 400;
end
s = r.Ft ./ (g.b .* g.mn) .* Y_eps .* Y_beta .* K_F;
r.S_F1 = 2 * f.sFlim1 * f.YNT * YM1 ./ (s .* (3.47 + 13.2 ./ zn(g.z1)));
r.S_F2 = 2 * f.sFlim2 * f.YNT * YM2 ./ (s .* (3.47 + 13.2 ./ zn(z2)));
end

function k = reserveOf(r, in, f, ~, ~, ring)
% How many times the torque of a mesh can grow until its first rated or static safety
% factor meets its limit: the root stress goes with the torque, the flank stress with its
% square root, and the static factors follow from the life factors.
[ZN2, YN2] = deal(in.ZNT_static, in.YNT_static);
if ring
    [ZN2, YN2] = deal(in.ring_ZNT_static, in.ring_YNT_static);
end
S = {r.S_H1, r.S_H2, r.S_H1 * in.ZNT_static / f.ZNT / sqrt(in.K_over), r.S_H2 * ZN2 / f.ZNT / sqrt(in.K_over)};
k = Inf;
for j = 1:4
    k = min(k, (S{j} / in.SH_min).^2);
end
S = {r.S_F1, r.S_F2, r.S_F1 * in.YNT_static / f.YNT / in.K_over, r.S_F2 * YN2 / f.YNT / in.K_over};
for j = 1:4
    k = min(k, S{j} / in.SF_min);
end
end

function P = meshLoss(g, T1, n1, E)
% gbd.calc.efficiency.meshLoss; a contact ratio its formula does not hold for counts 0, so
% that the sum stays a lower bound.
u = g.z2 ./ g.z1;
sgn = 1 - 2 * g.internal;
e1 = g.z1 / (2 * pi) .* (g.t1 - tan(g.at));
e2 = sgn * g.z2 / (2 * pi) .* (g.t2 - tan(g.at));
H = pi * (u + sgn) ./ (g.z1 .* u * cos(g.bb)) .* (1 - g.ea + e1.^2 + e2.^2);
H(g.ea < 1 | g.ea > 2) = 0;
F_bt = 2000 * T1 ./ (g.d1 * cos(g.at));
v = 2 * pi * g.d1 .* n1 / 60000 * sin(g.at);
[r1, r2] = deal(g.d1 / 2 * sin(g.at) / cos(g.bb), g.d2 / 2 * sin(g.at) / cos(g.bb));
mu = 0.048 * (F_bt ./ g.b ./ (v .* (r1 .* r2 ./ (r2 + sgn * r1)))).^0.2 * E.eta^(-0.05) * E.Ra^0.25;
P = T1 .* n1 * 2 * pi / 60 .* mu .* H;
end

function P = windage(d, b, n, E)
% gbd.calc.efficiency.windageLoss.
R = d / 2000;
P = 1000 * 2.82e-7 * (1 + 2.3 * b / 1000 ./ R) .* abs(n).^2.8 .* R.^4.6 * (0.028 * E.eta + 0.019)^0.2;
end
