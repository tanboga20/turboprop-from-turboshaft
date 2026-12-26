function G = grid(in, st, opt)
%GRID Every module and face width of many stages at once: what passes, and what it weighs and loses.
%   G = gbd.goal.grid(in, st)
%   G = gbd.goal.grid(in, st, opt)
%
%   in are the sizing inputs and st the stage sets, a struct of columns (nx1):
%     kind    'parallel' or 'planetary' (one text for all)
%     z1, z2, beta   of parallel stages: the teeth and the helix angle [deg] (one number)
%     zs, zp, zr, N, gap   of planetary stages (gbd.arch.stage.planetarySets)
%     T, n    the torque [N·m] and speed [rpm] of the pinion or sun, as the stage is sized
%     share   T times share is the torque at the maximum continuous power
%     paths   how many alike stages work side by side (2 in M3), one number
%     pinions, gears   how many pinions and gears of a parallel stage turn
%     last    (optional, false) true for the stage whose gear or carrier sits on the propeller
%             shaft
%     T_least (optional, T) the least torque of the input shaft where T is only the largest one it
%             can have [N·m]
%     shafts  (optional, 1xq) the shafts of a parallel stage whose loads follow from it alone:
%             name ('d_in', 'd_mid'), gear ('d1' or 'd2', the gear it carries), T and n (nx1)
%     sized   (optional, false) true: their bearings lose the least that any diameter
%             gbd.size.shafts can give these shafts leaves
%   opt has the fields, each optional: modules (in.modules), widths (gbd.arch.stage.widths),
%   KHb (in.f.KHb), v_max (Inf) [m/s], oil, the oil and the flanks the losses are calculated
%   with (gbd.calc.efficiency.conditions), and reserve (true): false leaves the planet bearings
%   out of k, which costs most of the time and only a search for the margin needs.
%   G has mn and psi (1xm: the variants, by module within each width) and, nxm each,
%     ok      the stage passes the criteria of the search with this variant: the ratings of
%             its gears (iso6336_lite) with the life factors the sizing takes
%             (gbd.arch.stage.gearLife), the post gap, the life and static safety of
%             roller planet bearings and the pitch line speed. A tolerance of 1e-9 keeps a
%             stage on its limit; gbd.arch.stage.variant decides when the variant is opened.
%             The film, pressure and temperature of plain planet bearings are not checked,
%             nor is the life of roller ones with tilt, clearance and oil (L_nm of
%             gbd.arch.stage.rollerLife), which takes a millisecond each: opening shows them
%     b       face width [mm]
%     mass    the mass its drawn parts have [kg]: gears, planet bearings, carrier, and what holds
%             the ring gear in the housing (gbd.arch.layout.gearVolume and planetaryVolumes, the
%             functions of gbd.arch.layout.drawnMass). Its gears sit on the shafts of the bores
%             below; gbd.goal.bound corrects them for a thicker shaft. Inf where it does not pass.
%             A plain planet bearing has the largest or the smallest bore it can have, whichever
%             is lighter
%     loss    what its meshes, planet bearings and turning gears lose at the maximum
%             continuous power [W] (gbd.calc.efficiency); the film of plain planet bearings
%             is left out; with the main bearings of the shafts given in st
%     k       load reserve: how many times the torque can grow until its first tooth or
%             planet bearing criterion fails (gbd.goal.reserve); a mesh that fails ends it
%             first; L_nm can only lower it
%     L10     life of one planet bearing over the duty [h] by ISO 281, L_nm left out; Inf
%             without roller bearings
%   and the dimensions [mm] gbd.goal.bound needs: D, the largest diameter (the tip circle of
%   the gear, the outside of the ring), da1, da2 and a of parallel stages, t_c, the plate of
%   the carrier, and ds, the sun, of planetary ones, d_in and d_mid of the shafts given,
%   with M_in and M_mid, their bending moments [N·m]; and
%   the bores the masses rest on: bore1 of the pinion and bore2 of the gear, or d_sun. They are
%   those of the shafts given, else the smallest a shaft can have that carries its torque alone.
%   The ratings are those of the sizing functions written for arrays; GoalMeasureTest compares
%   them with the original. The life factors and the losses come from the functions the sizing
%   and the efficiency page call themselves (gbd.arch.stage.gearLife, gbd.calc.efficiency).

if nargin < 3
    opt = struct();
end
opt = filled(opt, struct('modules', in.modules, 'widths', gbd.arch.stage.widths(), 'KHb', in.f.KHb, ...
    'v_max', Inf, 'oil', gbd.calc.efficiency.conditions(in), 'reserve', true));
[mn, psi] = ndgrid(opt.modules, opt.widths);
[mn, psi] = deal(reshape(mn, 1, []), reshape(psi, 1, []));
f = in.f;
f.KHb = opt.KHb;
E = opt.oil;
st.last = isfield(st, 'last') && st.last;
if ~isfield(st, 'T_least')
    st.T_least = st.T;
end
if strcmp(st.kind, 'parallel')
    G = parallel(in, f, st, mn, psi, E);
else
    G = planetary(in, f, st, mn, psi, E, opt.reserve);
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
% size_stage1 at every variant.
beta = deg2rad(st.beta);
d1 = st.z1 .* mn / cos(beta);
b = ceil(psi .* d1);
g = geometry(st.z1, st.z2, mn, beta, b, false, in.alpha_n);
contacts = st.paths ./ [st.pinions st.gears];              % how often a tooth meets a mate in a turn
life = gbd.arch.stage.parallelLife(st.z1, st.z2, st.n, contacts, in);
r = rating(g, st.T, st.n, f, life, 1, 1);
k = reserveOf(r, in, life, false, mn);
G.ok = k >= 1 - 1e-9;
[G.b, G.k, G.v, G.Ft] = deal(b, k, r.v, r.Ft);
G.loss = st.paths * meshLoss(g, st.T .* st.share, st.n, E) ...
    + st.pinions * windage(g.d1, b, st.n, E) + st.gears * windage(g.d2, b, st.n .* st.z1 ./ st.z2, E);
if isfield(st, 'shafts')                    % the shafts whose loads this stage alone gives
    G.y = 0;
    F = struct('Ft', r.Ft, 'Fr', r.Ft * tan(g.at), 'Fa', r.Ft * tan(beta), 'rg', []);
    for s = st.shafts
        F.rg = g.(s.gear) / 2;
        x = gbd.goal.gearShafts(in, F, b + in.span1_extra, s.T, s.n, st.share, E, isfield(st, 'sized') && st.sized);
        G.(s.name) = x.d;
        G.(strrep(s.name, 'd_', 'M_')) = x.M;
        G.loss = G.loss + x.loss;
        G.y = max(G.y, x.y);
        G.ok = G.ok & isfinite(x.d);
    end
end
if isfield(G, 'd_in')
    G.bore1 = G.d_in;
else
    G.bore1 = byTorque(st.T_least * st.paths / st.pinions, in) + zeros(size(b));
end
if isfield(G, 'd_mid')
    G.bore2 = G.d_mid;
elseif st.last
    G.bore2 = onProp(in) + zeros(size(b));
else
    G.bore2 = byTorque(st.T_least .* st.z2 ./ st.z1 * st.paths / st.gears, in) + zeros(size(b));
end
r = gbd.arch.layout.drawnRules(in);
i = G.ok;
of = @(x) at(x, i);
[m, w] = deal(of(mn), b(i));
G.mass = Inf(size(i));
pinions = st.pinions * (gbd.arch.layout.toothedArea(of(g.d1), m, 1) - pi / 4 * of(G.bore1).^2) .* w;
G.mass(i) = in.rho_steel * (pinions + st.gears * gbd.arch.layout.gearVolume(of(g.d2), m, w, of(G.bore2), r));
G.mass(isnan(G.mass)) = Inf;
G.L10 = Inf(size(b));
[G.da1, G.da2, G.a, G.D] = deal(g.da1, g.da2, g.a, g.da2);
end

function d = onProp(in)
% The smallest propeller shaft [mm]; Inf when none is enough.
d = Inf;
prop = gbd.arch.layout.propShaft(gbd.arch.layout.forShaft(in, 'prop'));
if ~isempty(prop)
    d = prop.sh.d_o;
end
end

function x = at(x, i)
% The values of x, a number, a row, a column or the whole array, at the logical index i.
x = x + zeros(size(i));
x = x(i);
end

function G = planetary(in, f, st, mn, psi, E, reserve)
% planet_stage and planet_bearing at every variant.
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
life = gbd.arch.stage.planetLife(zs, zp, zr, N, st.n, in);  % columns: sun, planet, ring
[mesh, ring] = deal(struct('Z', life.Z(:, 1:2), 'Y', life.Y(:, 1:2)), struct('Z', life.Z(:, 2:3), 'Y', life.Y(:, 2:3)));
mesh.Z(~first, :) = life.Z(~first, [2 1]);
mesh.Y(~first, :) = life.Y(~first, [2 1]);
sp = geometry(z1, z2, mn, 0, b, false, in.alpha_n);
r1 = rating(sp, T1, n1, f, mesh, YM1, YM2);
k = reserveOf(r1, in, mesh, false, mn);
% planet and ring
fr = f;
[fr.sHlim2, fr.sFlim2] = deal(in.ring_sHlim, in.ring_sFlim);
pr = geometry(zp, zr, mn, 0, b, true, in.alpha_n);
r2 = rating(pr, Tp, n_p_rel, fr, ring, in.YM_planet, f.YM2);
k = min(k, reserveOf(r2, in, ring, true, mn));
gap = mn .* st.gap;
G.ok = k >= 1 - 1e-9 & gap >= in.post_gap_min * (1 - 1e-9);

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
plain = gbd.arch.stage.isPlain(in);
if plain
    m_planet = m_gear;                      % the largest bore leaves the lightest planet
    P_brg = 0;
    G.L10 = Inf(size(b));
    F_c = m_planet .* (ds + dp) / 2 / 1000 .* (n_c * 2 * pi / 60 * in.overspeed).^2;
    least = hypot(in.K_over * F_gear, F_c) ./ (gbd.arch.stage.plainOptions(in).p_lim_MPa * L_w);
    G.ok = G.ok & least <= D_or * (1 + 1e-9);              % the mean pressure is least in the largest bore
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
    i = G.ok;
    G.ok = G.ok & G.L10 >= gbd.arch.stage.leastL10(in) * (1 - 1e-8) ...     % its reserve is at least 1
        & (C0 / in.s0_min).^2 >= ((in.K_over * F_gear).^2 + (in.overspeed^2 * F_c).^2) * (1 - 1e-8);
    if reserve
        F_c = F_c .* ones(size(k));
        n_i = n_p_rel .* ones(size(k));
        k(i) = min(k(i), gbd.goal.reserve('bearing', F_gear(i), F_c(i), C(i), C0(i), n_i(i), in));
    end
    P1 = hypot(st.share .* F_gear ./ kg, F_c);
    [f0, f1] = gbd.calc.efficiency.planetFactors(L_w, D_w, d_pin);
    P_brg = N .* gbd.calc.efficiency.bearingLoss(D_pw, n_p_rel, E.nu, P1, f0, f1).P;
end
[G.b, G.k, G.v] = deal(b, k, r1.v);
rim = 3.5;                                  % modules (gbd.arch.stage.ringMass)
if isfield(in, 'ring_rim')
    rim = in.ring_rim;
end
G.D = zr .* mn + 2.5 * mn + 2 * rim * mn;
d_c = ds + 2 * dp;
G.d_sun = byTorque(st.T_least, in) + zeros(size(b));
r = gbd.arch.layout.drawnRules(in);
G.t_c = gbd.arch.layout.plateOf(b, in, r);
if st.last                                  % its carrier drives the propeller shaft
    d_hub = onProp(in);
    tc = gbd.arch.layout.plateOf(b, in, r);
    own = gbd.arch.layout.propEnd(d_hub, in, r, gbd.arch.layout.forShaft(in, 'prop').shaft_bore * d_hub);
    L_hub = max(own.K, tc + r.coupling_hub_min) - tc;
else
    own = [];
    d_hub = byTorque(st.T .* (1 + zr ./ zs), in);
    L_hub = r.carrier_side - r.running_clearance - r.planet_side_clearance;
end
i = G.ok;
of = @(x) at(x, i);
q = struct('ds', of(ds), 'dp', of(dp), 'dr', of(zr .* mn), 'm', of(mn), 'b', b(i), 'zs', of(zs), 'zr', of(zr), ...
    'N', of(N), 'D_h', of(G.D), 'Ft', of(2000 * st.T ./ N ./ ds), 'd_sun', of(G.d_sun), 'd_hub', of(d_hub), ...
    'L_hub', of(L_hub));
G.mass = Inf(size(i));
if plain
    small = max(of(least), 0);              % the smallest bore the pressure allows
    G.mass(i) = min(planetaryMass(q, of(D_or), of(D_or), 0, own, in, r), planetaryMass(q, small, small, 0, own, in, r));
else
    G.mass(i) = planetaryMass(q, of(D_or), of(d_pin), of(Z * pi / 4 .* D_w.^2 .* L_w), own, in, r);
end
G.mass(isnan(G.mass)) = Inf;
G.loss = N .* (meshLoss(sp, T1 .* st.share, n1, E) + meshLoss(pr, Tp .* st.share, n_p_rel, E)) + P_brg ...
    + windage(ds, b, st.n, E) + N .* windage(dp, b, n_c - n_p_rel, E) + windage(d_c, b + 2 * G.t_c, n_c, E);
G.ds = ds;
end

function m = planetaryMass(q, D_or, d_pin, rollers, own, in, r)
% A planetary stage and what holds its ring in the housing [kg]. own is the end of the propeller
% shaft that drives in the hub of its carrier, or [].
[q.D_or, q.d_pin, q.rollers] = deal(D_or, d_pin, rollers);
if ~isempty(own)
    tc = gbd.arch.layout.plateOf(q.b, in, r);
    room = floor(q.ds + q.dp - d_pin - 2 * (r.shaft_edge_chamfer + r.shoulder_fillet) + 1e-9);
    [q.D_hub, L] = gbd.arch.layout.hubOf(own, q.L_hub + tc, room);
    q.L_hub = L - tc;
end
[V, hold] = gbd.arch.layout.planetaryVolumes(q, in, r);
[cast, steel] = gbd.arch.layout.ringSeat(q.D_h, q.b, hold, r);
cast = cast + min(gbd.arch.layout.sleeveInShell(hold.sleeve, q.b, q.D_h + 30, 0, r), 0);   % at most this lies in the shell
m = in.rho_steel * (V.sun + V.planets + V.ring + V.pins + steel) + gbd.mat.rho(in, 'carrier') * V.carrier + in.rho_al * cast;
end

% ---------------------------------------------------------------- the relations

function g = geometry(z1, z2, mn, beta, b, internal, alpha_n_deg)
% As gear_geometry.
g.at = atan(tan(deg2rad(alpha_n_deg)) / cos(beta));
mt = mn / cos(beta);
[g.d1, g.d2] = deal(z1 .* mt, z2 .* mt);
[db1, db2] = deal(g.d1 * cos(g.at), g.d2 * cos(g.at));
[g.db1, g.db2] = deal(db1, db2);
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

function r = rating(g, T1, n1, f, life, YM1, YM2)
% As iso6336_lite: the stresses times the single pair factors, and the root safeties, with
% the life factors of the gears 1 and 2, the columns of life.Z and life.Y.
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
r.S_H1 = f.sHlim1 * life.Z(:, 1) * f.ZLvR ./ (Z_B .* sigma_H);
r.S_H2 = f.sHlim2 * life.Z(:, 2) * f.ZLvR ./ (Z_D .* sigma_H);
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
Y_X = gbd.calc.shared.sizeFactor(g.mn);
r.S_F1 = 2 * f.sFlim1 * life.Y(:, 1) .* YM1 .* Y_X ./ (s .* (3.47 + 13.2 ./ zn(g.z1)));
r.S_F2 = 2 * f.sFlim2 * life.Y(:, 2) .* YM2 .* Y_X ./ (s .* (3.47 + 13.2 ./ zn(z2)));
end

function k = reserveOf(r, in, life, ring, mn)
% How many times the torque of a mesh can grow until its first rated or static safety
% factor meets its limit: the root stress goes with the torque, the flank stress with its
% square root, and the static factors follow from the life factors.
[ZN2, YN2] = deal(in.ZNT_static, in.YNT_static);
if ring
    [ZN2, YN2] = deal(in.ring_ZNT_static, in.ring_YNT_static);
end
S = {r.S_H1, r.S_H2, r.S_H1 * in.ZNT_static ./ life.Z(:, 1) / sqrt(in.K_over), r.S_H2 * ZN2 ./ life.Z(:, 2) / sqrt(in.K_over)};
k = Inf;
for j = 1:4
    k = min(k, (S{j} / in.SH_min).^2);
end
u = in.K_over * gbd.calc.shared.sizeFactor(mn);          % the static root rating takes no size factor
S = {r.S_F1, r.S_F2, r.S_F1 * in.YNT_static ./ life.Y(:, 1) ./ u, r.S_F2 * YN2 ./ life.Y(:, 2) ./ u};
for j = 1:4
    k = min(k, S{j} / in.SF_min);
end
end

function P = meshLoss(g, T1, n1, E)
% gbd.calc.efficiency.meshLoss; a contact ratio its formula does not hold for counts 0, so
% that the sum stays a lower bound.
g = struct('z1', g.z1, 'z2', g.z2, 'd1', g.d1, 'd2', g.d2, 'da1', g.da1, 'da2', g.da2, 'db1', g.db1, 'db2', g.db2, ...
    'b', g.b, 'alpha_t', g.at, 'beta_b', g.bb, 'eps_alpha', g.ea, 'internal', g.internal);
P = gbd.calc.efficiency.meshLoss(g, T1, n1, E.eta, E.Ra, E.XL).P_loss;
P(isnan(P)) = 0;
end

function P = windage(d, b, n, E)
P = gbd.calc.efficiency.windageLoss(d, b, n, E.eta);
end
