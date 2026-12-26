function P = parts(res, which)
%PARTS The parts of a design: its meshes, planetary stages, shafts and bearings.
%   P = gbd.arch.parts(res) reads the selected design of a gbd.run result res
%   (res.R.best, with its sizing inputs res.R.in) into one structure that does not
%   depend on the architecture; the calculators take their design values from it. P has
%   the fields
%     arch        the architecture code (res.arch)
%     meshes      1xK struct array, one per gear mesh
%     planetary   1xK struct array, one per planetary stage
%     shafts      1xK struct array, one per shaft
%     bearings    1xK struct array, one per main bearing
%   An empty res, a run without a design (res.ok false or no res.R.best) or an
%   architecture this function has no recipe for gives arch '' and four 0x0 arrays with
%   their fields.
%
%   P = gbd.arch.parts(res, 'all') puts the meshes, shafts and bearings of the accessory gearbox
%   (res.agb, a gbd.agb.run result) behind those of the reducer, with labels that begin with
%   AGB (gbd.agb.parts); without one it is gbd.arch.parts(res). 'reducer' is the default.
%
%   Every part has the fields key (once in its array), entry (the id of its trace entry),
%   tag (the suffix its rows carry in that entry, '' for none), label_tr and label_en
%   (data/strings/calc.csv, with its tooth counts), the fields of its kind, in (the
%   sizing inputs of the run; of a mesh or a planetary stage of a chosen design those of
%   its stage, gbd.arch.stage.only) and ref (the values the design stored for it):
%     meshes     z1 z2 mn beta alpha_n b internal (the inputs of gear_geometry,
%                angles in degrees; gear 1 the smaller gear), T1 [N·m] and n1 [rpm], the
%                torque and speed of gear 1 its rating used (T1 = Ft d1/2000 and
%                n1 = 60000 v/(π d1) from the stored rating), f (the factor struct of
%                iso6336_lite, K_gamma and the life factors of the two gears
%                included), f_st (the same with the static life factors), life (those of
%                gbd.arch.stage.gearLife for gears 1 and 2: basis, load cycles), K_st (the static load factor), SH_min, SF_min,
%                SH_min_st, SF_min_st (the limits of the static check, [] for the same), v_max
%                [m/s]; ref.g, ref.r, ref.rs: the stored geometry, rating and static
%                rating. A mesh of M3 is one of the two alike meshes of its stage, at
%                the torque of one path; the rows of its second stage name the gears 3
%                and 4 (S_F,3 and S_F,4: gears 1 and 2 of the part)
%     planetary  zs zp zr N m b, Ts [N·m] and ns [rpm] (the sun torque and speed the
%                stage was sized at, Ts = Ft d_s N/2000 and ns = n_c (1 + zr/zs) from the
%                stored stage), Kgam, bearing ('roller' or 'plain', its planet bearings);
%                ref: planet_stage output, bearing brg included (for plain
%                planet bearings the output of gbd.arch.stage.plainPlanetarySize, whose brg
%                holds no rolling bearing's fields)
%     shafts     d_o d_i [mm], T M_alt F_a T_lim M_lim F_a_lim (the loads of
%                shaft_check) [N·m, N], n [rpm], F_r [N] (the transverse load at its
%                disc: the mesh force sqrt(Ft² + Fr²) of a gear shaft, the propeller
%                weight m_p g of the propeller shaft, 0 for a shaft that carries torque
%                only), crit (model 'simply_supported' with the disc at x = L/2, a = [],
%                or 'overhung' with the overhang a, x = []; L [mm] and the disc mass m_d
%                [kg]); ref.sh (the shaft_check output), ref.n_cr (the stored critical
%                speed) and ref.n_lim (its limit, ncr_margin n_cont_max n) [rpm];
%                critical_speed gives ref.n_cr again from crit.
%                A propeller shaft that also carries a gear at mid-span (M0, M3): the
%                stored critical speed sums the overhung propeller and the gear disc by
%                Dunkerley's formula (gbd.arch.layout.gearPropShaft). crit keeps the
%                overhung model with the gear moved to the propeller's place, m_d =
%                m_p + m_gear L_p³/(16 a_p² (L_p + a_p)), which gives that sum for any
%                section. F_r stays the propeller weight m_p g at the overhang: the
%                gear's mesh force at mid-span is outside the one-load model of the part
%                (a deflection from F_r leaves it out); its bending moments are in M_alt
%                and M_lim.
%                The input shaft of M3 meshes with both idlers at ±α from the line of
%                centres: F_r is their resultant, 2|cos α| sqrt(Ft² + Fr²). One part
%                stands for its two alike idler shafts, sized at the more heavily loaded
%                one at the torque of one path: its stored critical speed sums its gear
%                at x_2 and its pinion at x_3 by Dunkerley's formula
%                (gbd.arch.layout.gearShaft); crit keeps one disc at mid-span, m_d =
%                Σ m_k 16 x_k² (L − x_k)²/L⁴, which gives that sum for any section; F_r
%                is the larger of its two mesh forces, the other outside the one-load
%                model (its bending moments are in M_alt and M_lim).
%                The m_d of these propeller and idler shafts is an equivalent mass of the
%                critical speed model, not the mass of a part
%     bearings   type ('roller' or 'QJ'), F (its duty spectrum [t F_r F_a], rows of time
%                share and loads [N]), n [rpm], P0 [N] (the static load), d [mm] (the
%                bore, the shaft's outer diameter), psi [rad] (the slope of the shaft in a
%                roller bearing at the largest load of F, by gbd.calc.shaft.deflection: a
%                gear shaft bent by a force in the middle, twice the bearing's load; the
%                propeller shaft by the propeller's weight and bending moment, and by its
%                gear if it has one; 0 for a QJ); ref: bearing_req output
%   Each recipe gives the stored values again through the sizing functions within
%   1e-9 (gear_geometry, iso6336_lite, planet_stage, shaft_check, bearing_req).
%   Keys: a parallel stage 'stageK' (tag ''), a planetary stage 'stageK' with the meshes
%   'stageK_sp' (sun-planet, tag 'sp') and 'stageK_pr' (planet-ring, tag 'pr'), a shaft
%   by its field of the design ('inp', 'mid', 'idler', 'quill', 'inter', 'prop'; tags
%   'in', 'mid', 'prop'), a bearing '<shaft>_<bearing>' ('inp_roller' tag 'in,roller',
%   'inp_QJ' 'in,QJ', 'prop_QJ' 'prop,QJ', 'prop_roller_out' 'prop,outer',
%   'prop_roller_in' 'prop,inner').

if isstruct(res) && isfield(res, 'parts')   % listed before, for a design that is being sized
    P = res.parts;                          % (gbd.size.shafts)
    return
end
P = struct('arch', '', 'meshes', emptyOf('meshes'), 'planetary', emptyOf('planetary'), ...
    'shafts', emptyOf('shafts'), 'bearings', emptyOf('bearings'));
if isempty(res) || ~isstruct(res) || ~isfield(res, 'ok') || ~isequal(res.ok, true) ...
        || ~isfield(res, 'R') || ~isstruct(res.R) || ~isfield(res.R, 'best') || isempty(res.R.best)
    return
end
L = res.R.best;
in = res.R.in;
switch res.arch
    case 'M0'
        [meshes, planetary, shafts, bearings] = m0(L, in);
    case 'M1'
        [meshes, planetary, shafts, bearings] = m1(L, in);
    case 'M2'
        [meshes, planetary, shafts, bearings] = m2(L, in);
    case 'M3'
        [meshes, planetary, shafts, bearings] = m3(L, in);
    case 'M4'
        [meshes, planetary, shafts, bearings] = m4(L, in);
    otherwise
        return
end
P.arch = res.arch;
P.meshes = meshes;
P.planetary = planetary;
P.shafts = shafts;
P.bearings = bearings;
if nargin > 1 && strcmp(which, 'all') && isfield(res, 'agb')
    Q = gbd.agb.parts(res.agb, in);
    P.meshes = [reshape(P.meshes, 1, []), Q.meshes];
    P.shafts = [reshape(P.shafts, 1, []), Q.shafts];
    P.bearings = [reshape(P.bearings, 1, []), Q.bearings];
end
end

% ---------------------------------------------------------------- architectures

function [meshes, planetary, shafts, bearings] = m0(L, in)
% M0: one offset helical stage; the pinion on the input shaft, the gear on the
% propeller shaft (gbd.arch.m0.run: pinionShaft, propellerShaft).
s = L.s;
meshes = parallelMesh('stage1', '1', s, gbd.arch.stage.helixAngle('helical'), L.key.v_max(1), one(in, 1));
planetary = emptyOf('planetary');
L1 = s.b + in.span1_extra;
[inp, inpBearings] = gearShaftParts('inp', 'in', L.inp, in.T_PT, L1, rgb_mass('pinion', in, s.g.d1, s.b), s.r, in);
[prop, propBearings] = propParts(L.prop, in, rgb_mass('gear2', in, s.g.d2, s.b));
shafts = [inp, prop];
bearings = [inpBearings, propBearings];
end

function [meshes, planetary, shafts, bearings] = m1(L, in)
% M1, the example: an offset parallel stage and a planetary stage; the pinion on the input
% shaft, the gear on the intermediate shaft, which drives the sun (rgb_layout:
% stage1_shaft twice, then the propeller shaft).
t = L.t;
s1 = L.s1;
meshes = [parallelMesh('stage1', '1', s1, in.beta1, L.key.v_max(1), one(in, 1)), ...
    planetMeshes('stage2', '2', t, L.s2, L.key.v_max(2), one(in, 2))];
planetary = planetaryOf('stage2', '2', t, L.s2, one(in, 2));
L1 = s1.b + in.span1_extra;
[inp, inpBearings] = gearShaftParts('inp', 'in', L.inp, in.T_PT, L1, rgb_mass('pinion', in, s1.g.d1, s1.b), s1.r, in);
[mid, midBearings] = gearShaftParts('mid', 'mid', L.mid, in.T_PT * t.u1, L1, ...
    rgb_mass('gear2', in, s1.g.d2, s1.b), s1.r, in);
[prop, propBearings] = propParts(L.prop, in);
shafts = [inp, mid, prop];
bearings = [inpBearings, midBearings, propBearings];
end

function [meshes, planetary, shafts, bearings] = m2(L, in)
% M2: two planetary stages; the input shaft drives the first sun, the intermediate
% shaft from the first carrier the second sun (gbd.arch.m2.run: quillShaft twice).
meshes = [planetMeshes('stage1', '1', L.t1, L.s1, L.key.v_max(1), one(in, 1)), ...
    planetMeshes('stage2', '2', L.t2, L.s2, L.key.v_max(2), one(in, 2))];
planetary = [planetaryOf('stage1', '1', L.t1, L.s1, one(in, 1)), planetaryOf('stage2', '2', L.t2, L.s2, one(in, 2))];
quill = quillParts('quill', 'in', L.quill, in.T_PT, rgb_mass('sun', in, L.s1.ds, L.s1.b), in);
inter = quillParts('inter', 'mid', L.inter, in.T_PT * L.t1.i, rgb_mass('sun', in, L.s2.ds, L.s2.b), in);
[prop, bearings] = propParts(L.prop, in);
shafts = [quill, inter, prop];
end

function [meshes, planetary, shafts, bearings] = m3(L, in)
% M3: two offset spur stages over two alike idler paths (gbd.arch.m3.run: inputShaft,
% idlerShaft, propellerShaft). A mesh part is one of the two alike meshes of its stage and
% the idler shaft part one of the two alike idler shafts, each at the loads of one path.
s1 = L.s1;
s2 = L.s2;
beta = gbd.arch.stage.helixAngle('spur');
meshes = [parallelMesh('stage1', '1', s1, beta, L.key.v_max(1), one(in, 1)), ...
    parallelMesh('stage2', '2', s2, beta, L.key.v_max(2), one(in, 2))];
planetary = emptyOf('planetary');
% the input pinion meshes with both idlers, at ±α from the line of centres: the
% resultant of the two meshes is 2|cos α| times one
k = 2 * abs(cos(L.g.alpha));
both = struct('Ft', k * s1.r.Ft, 'Fr', k * s1.r.Fr);
[inp, inpBearings] = gearShaftParts('inp', 'in', L.inp, in.T_PT, L.inp.L, ...
    rgb_mass('pinion', in, s1.g.d1, s1.b), both, in);
% the idler shaft: its gear at x_2 and its pinion at x_3 moved to one disc at mid-span,
% m_d = sum of m_k 16 x_k^2 (L - x_k)^2/L^4, which gives the Dunkerley sum of gearShaft
% for any section; its transverse load the larger of its two mesh forces
q = L.idler;
m = [rgb_mass('gear2', in, s1.g.d2, s1.b), rgb_mass('pinion', in, s2.g.d1, s2.b)];
m_d = sum(m .* 16 .* q.x.^2 .* (q.L - q.x).^2) / q.L^4;
r = s1.r;
if hypot(s2.r.Ft, s2.r.Fr) > hypot(s1.r.Ft, s1.r.Fr)
    r = s2.r;
end
[idler, idlerBearings] = gearShaftParts('idler', 'mid', q, in.T_PT * L.t.u1 / 2, q.L, m_d, r, in);
[prop, propBearings] = propParts(L.prop, in, rgb_mass('gear2', in, s2.g.d2, s2.b));
shafts = [inp, idler, prop];
bearings = [inpBearings, idlerBearings, propBearings];
end

function [meshes, planetary, shafts, bearings] = m4(L, in)
% M4: one planetary stage; the input shaft drives the sun (gbd.arch.m4.run: quillShaft).
meshes = planetMeshes('stage1', '1', L.t, L.s, L.key.v_max(1), one(in, 1));
planetary = planetaryOf('stage1', '1', L.t, L.s, one(in, 1));
quill = quillParts('quill', 'in', L.quill, in.T_PT, rgb_mass('sun', in, L.s.ds, L.s.b), in);
[prop, bearings] = propParts(L.prop, in);
shafts = [quill, prop];
end

function in = one(in, k)
% The inputs stage k was sized with: those of the run, for a chosen design with the module,
% the width and the face load factor of the stage (gbd.arch.stage.only).
in = gbd.arch.stage.only(in, k);
end

% ---------------------------------------------------------------- meshes and stages

function e = parallelMesh(key, stage, s, beta, v_max, in)
% The mesh of a parallel stage s (size_stage1 output: g, r, rs), sized with the
% factors of in and the static life factors in the static check.
f_st = in.f;
f_st.ZNT = in.ZNT_static;
f_st.YNT = in.YNT_static;
life = pairLife(lifeOf(s, in, {'case', 'case'}), [1 2]);
label = say('calc_part_mesh', stage, words('calc_part_pair'), sprintf('%d/%d', s.g.z1, s.g.z2));
e = mesh(key, key, '', label, s.g, s.r, s.rs, beta, in.f, f_st, life, v_max, in);
end

function M = planetMeshes(id, stage, t, s, v_max, in)
% The sun-planet and planet-ring meshes of a planetary stage s (planet_stage
% output) of tooth set t, with the factors planet_stage gives them: K_gamma of the
% planet count, Y_M of the planet, the ring's limits and static life factors.
kg = in.Kgam(in.N_list == t.N);
f_sp = in.f;
f_sp.Kgam = kg;
if t.zs <= t.zp
    f_sp.YM2 = in.YM_planet;
else
    f_sp.YM1 = in.YM_planet;
end
f_pr = in.f;
f_pr.Kgam = kg;
f_pr.YM1 = in.YM_planet;
f_pr.sHlim2 = in.ring_sHlim;
f_pr.sFlim2 = in.ring_sFlim;
life = lifeOf(s, in, {'case', 'case', gbd.arch.stage.ringSteel(in)});
k = [1 2];                              % the smaller of the sun and the planet is gear 1
if t.zs > t.zp
    k = [2 1];
end
sp = mesh([id '_sp'], id, 'sp', say('calc_part_mesh', stage, words('calc_part_pair_sp'), ...
    sprintf('%d/%d', t.zs, t.zp)), s.g_sp, s.r_sp, s.rs_sp, 0, f_sp, staticFactors(f_sp, in, false), pairLife(life, k), v_max, in);
pr = mesh([id '_pr'], id, 'pr', say('calc_part_mesh', stage, words('calc_part_pair_pr'), ...
    sprintf('%d/%d', t.zp, t.zr)), s.g_pr, s.r_pr, s.rs_pr, 0, f_pr, staticFactors(f_pr, in, true), pairLife(life, [2 3]), v_max, in);
M = [sp, pr];
end

function fs = staticFactors(f, in, ring)
% The factors of the static check: the static life factors, the ring's own for gear 2
% of the planet-ring mesh (planet_stage).
fs = f;
fs.ZNT = in.ZNT_static;
fs.YNT = in.YNT_static;
if ring
    fs.ZNT2 = in.ring_ZNT_static;
    fs.YNT2 = in.ring_YNT_static;
end
end

function life = lifeOf(s, in, steel)
% The life factors of the gears of the stored stage s in the conditions in (gbd.arch.stage.
% gearLife); of a run stored before the gears were rated over the mission, those of the full
% torque for the whole life.
if isfield(s, 'life')
    life = gbd.arch.stage.gearLife(in, s.life.rate, s.life.steel);
else
    in.origin.mission = 'continuous';
    life = gbd.arch.stage.gearLife(in, NaN(1, numel(steel)), steel);
end
end

function life = pairLife(life, k)
% Of the life factors of a stage, those of the gears k = [k1 k2] of a mesh.
for f = {'rate', 'steel', 'n', 'Z', 'Y', 'nH', 'nF'}
    life.(f{1}) = life.(f{1})(k);
end
end

function e = mesh(key, entry, tag, label, g, r, rs, beta, f, f_st, life, v_max, in)
% A mesh part from its stored geometry g, rating r and static rating rs; the life factors of
% its gears (life) go into the factors f of the rating.
e = head(key, entry, tag, label);
e.z1 = g.z1;
e.z2 = g.z2;
e.mn = g.mn;
e.beta = beta;
e.alpha_n = in.alpha_n;
e.b = g.b;
e.internal = g.internal;
e.T1 = r.Ft * g.d1 / 2000;
e.n1 = 60000 * r.v / (pi * g.d1);
e.f = gbd.arch.stage.lifeFactors(f, life, [1 2]);
e.f_st = f_st;
e.life = life;
e.K_st = in.K_over;
e.SH_min = in.SH_min;
e.SF_min = in.SF_min;
[e.SH_min_st, e.SF_min_st] = deal([]);         % the static check keeps the same limits
e.v_max = v_max;
e.in = in;
e.ref = struct('g', g, 'r', r, 'rs', rs);
e = orderfields(e, fieldsOf('meshes'));
end

function e = planetaryOf(id, stage, t, s, in)
% A planetary stage part from its tooth set t and stored stage s.
label = say('calc_part_planetary', stage, sprintf('%d/%d/%d', t.zs, t.zp, t.zr), t.N);
e = head(id, id, '', label);
e.zs = t.zs;
e.zp = t.zp;
e.zr = t.zr;
e.N = t.N;
e.m = s.m;
e.b = s.b;
e.Ts = s.Ft_mesh * s.ds * t.N / 2000;
e.ns = s.n_c * (1 + t.zr / t.zs);
kinds = {'roller', 'plain'};
e.bearing = kinds{1 + gbd.arch.stage.isPlain(s.brg)};
e.Kgam = in.Kgam(in.N_list == t.N);
e.in = in;
e.ref = s;
e = orderfields(e, fieldsOf('planetary'));
end

% ---------------------------------------------------------------- shafts and bearings

function [x, B] = gearShaftParts(key, tag, g, T, L, m_d, r, in)
% A shaft that carries a gear midway between two rollers, with a QJ (rgb_layout
% stage1_shaft, gbd.arch.layout.gearShaft): g its stored shaft (M, R, F_a, n, sh,
% roller, QJ, n_cr), T its torque, L its span, m_d the gear's mass and r the rating of
% its mesh. Its rollers and QJ follow the mission at the torque share.
K = in.K_over;
crit = struct('model', 'simply_supported', 'L', L, 'm_d', m_d, 'a', [], 'x', L / 2);
x = shaft(key, tag, g.sh, [T, g.M, g.F_a, K * T, K * g.M, K * g.F_a], g.n, hypot(r.Ft, r.Fr), crit, ...
    g.n_cr, in);
mis = in.mission;
zero = zeros(size(mis, 1), 1);
D = gbd.calc.shaft.deflection('simply_supported', g.sh.d_o, g.sh.d_i, L, 2 * g.R * max(mis(:, 2)), ...
    L / 2, [], in.shaft_E);
B = [bearing([key '_roller'], [tag ',roller'], 'calc_part_bearing_roller', tag, 'roller', ...
        [mis(:, 1), g.R * mis(:, 2), zero], g.n, K * g.R, g.sh.d_o, D.theta_A, g.roller, in), ...
    bearing([key '_QJ'], [tag ',QJ'], 'calc_part_bearing_QJ', tag, 'QJ', ...
        [mis(:, 1), zero, g.F_a * mis(:, 2)], g.n, K * g.F_a, g.sh.d_o, 0, g.QJ, in)];
end

function x = quillParts(key, tag, q, T, m_d, in)
% A shaft that carries torque only, its sun its disc midway, and has no bearing in the
% gearbox (gbd.arch.layout.quillShaft): q its stored shaft (M, F_a, n, L, sh, n_cr) and
% T its torque.
crit = struct('model', 'simply_supported', 'L', q.L, 'm_d', m_d, 'a', [], 'x', q.L / 2);
x = shaft(key, tag, q.sh, [T, q.M, q.F_a, in.K_over * T, 0, 0], q.n, 0, crit, q.n_cr, in);
end

function [x, B] = propParts(p, in, m_gear)
% The propeller shaft and its three bearings (gbd.arch.layout.propShaft,
% rgb_layout; or gbd.arch.layout.gearPropShaft when it also carries a gear, p.gear, of
% mass m_gear [kg] at mid-span): the propeller overhung by a_p beyond the outer roller,
% span L_p.
K = in.K_over;
a = in.prop_overhang;
Lp = in.prop_span;
th = in.thrust_spectrum;
crit = struct('model', 'overhung', 'L', Lp, 'm_d', in.m_prop, 'a', a, 'x', []);
if isfield(p, 'gear')
    % the gear disc moved to the propeller's place: Dunkerley's sum of the two discs
    % (gearPropShaft) is the overhung model with this mass, for any section
    crit.m_d = in.m_prop + m_gear * Lp^3 / (16 * a^2 * (Lp + a));
    Fa = p.gear.Fa;
    loads = [in.T_prop, p.M_alt, in.thrust + Fa, K * in.T_prop, p.M_lim, in.thrust + K * Fa];
    mis = in.mission;
    zero = zeros(size(mis, 1), 1);
    Fw1 = in.m_prop * in.g;
    gear = hypot(p.gear.R1, p.gear.R2);
    outer = mis(:, 2) * gear + (Fw1 * (1 + a / Lp) + in.M_1P * 1e3 / Lp);
    inner = mis(:, 2) * gear + (Fw1 * a / Lp + in.M_1P * 1e3 / Lp);
    F_QJ = [mis(:, 1), zero, th(:, 2) + mis(:, 2) * Fa];
    P0_QJ = in.thrust + K * Fa;
    F_out = [mis(:, 1), outer, zero];
    F_in = [mis(:, 1), inner, zero];
    F_mid = 2 * gear * max(mis(:, 2));
else
    loads = [in.T_prop, p.M_alt, in.thrust, K * in.T_prop, p.M_lim, in.thrust];
    F_QJ = [th(:, 1), zeros(size(th, 1), 1), th(:, 2)];
    P0_QJ = in.thrust;
    F_out = [1, p.R_out_1, 0];
    F_in = [1, p.R_in_1, 0];
    F_mid = 0;
end
% the propeller's weight and bending moment as one force at its overhang, the gear's in the
% middle; their slopes are added up
sh = p.sh;
slope = @(varargin) gbd.calc.shaft.deflection(varargin{1}, sh.d_o, sh.d_i, Lp, varargin{2:end}, in.shaft_E);
over = slope('overhung', in.m_prop * in.g + in.M_1P * 1e3 / a, [], a);
middle = slope('simply_supported', F_mid, Lp / 2, []);
x = shaft('prop', 'prop', p.sh, loads, in.n_prop, in.m_prop * in.g, crit, p.n_cr, in);
d = p.sh.d_o;
B = [bearing('prop_QJ', 'prop,QJ', 'calc_part_bearing_QJ', 'prop', 'QJ', F_QJ, in.n_prop, P0_QJ, d, 0, p.QJ, in), ...
    bearing('prop_roller_out', 'prop,outer', 'calc_part_bearing_outer', 'prop', 'roller', F_out, ...
        in.n_prop, p.R_out_lim, d, over.theta_B + middle.theta_B, p.roller_out, in), ...
    bearing('prop_roller_in', 'prop,inner', 'calc_part_bearing_inner', 'prop', 'roller', F_in, ...
        in.n_prop, p.R_in_lim, d, over.theta_A + middle.theta_A, p.roller_in, in)];
end

function e = shaft(key, tag, sh, loads, n, F_r, crit, n_cr, in)
% A shaft part: its section sh (shaft_check output), its loads [T M_alt F_a
% T_lim M_lim F_a_lim], speed, transverse load, critical speed model and stored
% critical speed.
e = head(key, 'layout.shafts', tag, upper1(shaftWords(key, tag)));
e.d_o = sh.d_o;
e.d_i = sh.d_i;
e.T = loads(1);
e.M_alt = loads(2);
e.F_a = loads(3);
e.T_lim = loads(4);
e.M_lim = loads(5);
e.F_a_lim = loads(6);
e.n = n;
e.F_r = F_r;
e.crit = crit;
e.in = in;
e.ref = struct('sh', sh, 'n_cr', n_cr, 'n_lim', in.ncr_margin * in.n_cont_max * n);
e = orderfields(e, fieldsOf('shafts'));
end

function e = bearing(key, tag, text, shaftTag, type, F, n, P0, d, psi, ref, in)
% A bearing part: its duty spectrum F, speed, static load, bore and tilt, ref its stored
% bearing_req output; its label the dictionary text text with its shaft's name.
e = head(key, 'layout.bearings', tag, upper1(say(text, shaftWords(key, shaftTag))));
e.type = type;
e.F = F;
e.n = n;
e.P0 = P0;
e.d = d;
e.psi = psi;
e.in = in;
e.ref = ref;
e = orderfields(e, fieldsOf('bearings'));
end

% ---------------------------------------------------------------- fields and texts

function e = head(key, entry, tag, label)
% The fields every part has first.
e = struct('key', key, 'entry', entry, 'tag', tag, 'label_tr', label{1}, 'label_en', label{2});
end

function F = fieldsOf(kind)
% The fields of a part of a kind, in their order.
switch kind
    case 'meshes'
        own = {'z1', 'z2', 'mn', 'beta', 'alpha_n', 'b', 'internal', 'T1', 'n1', 'f', 'f_st', 'life', ...
            'K_st', 'SH_min', 'SF_min', 'SH_min_st', 'SF_min_st', 'v_max'};
    case 'planetary'
        own = {'zs', 'zp', 'zr', 'N', 'm', 'b', 'Ts', 'ns', 'Kgam', 'bearing'};
    case 'shafts'
        own = {'d_o', 'd_i', 'T', 'M_alt', 'F_a', 'T_lim', 'M_lim', 'F_a_lim', 'n', 'F_r', 'crit'};
    case 'bearings'
        own = {'type', 'F', 'n', 'P0', 'd', 'psi'};
end
F = [{'key', 'entry', 'tag', 'label_tr', 'label_en'}, own, {'in', 'ref'}];
end

function E = emptyOf(kind)
% A 0x0 array of parts of a kind, with their fields.
F = fieldsOf(kind);
args = [F; repmat({{}}, 1, numel(F))];
E = struct(args{:});
end

function t = say(key, varargin)
% A dictionary text in both languages ({tr, en}), filled (gbd.calc.shared.say).
t = gbd.calc.shared.say(key, varargin{:});
end

function t = shaftWords(key, tag)
% The name of a shaft in words, by its tag: 'in', 'mid' or 'prop'. The middle shaft of a split path
% is an idler, as in its parts list.
if startsWith(key, 'idler')
    tag = 'idler';
end
t = words(['calc_part_shaft_' tag]);
end

function t = words(key)
% A dictionary text in both languages, as it stands.
t = {gbd.ui.str(key, 'tr'), gbd.ui.str(key, 'en')};
end

function t = upper1(t)
% A label {tr, en} with its first letter in upper case, each by its language.
t = {gbd.ui.upperFirst(t{1}, 'tr'), gbd.ui.upperFirst(t{2}, 'en')};
end
