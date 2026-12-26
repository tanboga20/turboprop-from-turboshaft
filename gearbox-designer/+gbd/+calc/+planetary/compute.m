function out = compute(in)
%COMPUTE The planetary stage calculator: assembly, coaxiality, neighbour clearance,
%   Willis speeds, load sharing, the strength of both meshes and the planet bearing.
%   out = gbd.calc.planetary.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.planetary.spec.
%
%   A simple stage: the sun the input, N evenly spaced planets, a fixed ring, the
%   carrier the output, spur teeth without profile shift. The conditions of the teeth
%   come first: assembly ((z_s + z_r)/N a whole number), coaxiality (z_r = z_s + 2 z_p),
%   the clearance between the tips of neighbouring planets g = 2a sin(π/N) − d_ap against
%   c_min·m, never less than max(0.5 m, 2 mm), and g_post,min,
%   undercut (z at least ⌊2/sin²α_n⌋, 17 at 20°), the ring's
%   tip circle outside its base circle (d_a,r ≥ d_b,r = m z_r cos α_n, the involute
%   starts at the base circle) and clear of the planet's root fillet. The Willis
%   speeds follow: n_c = n_s/i, i = 1 + z_r/z_s, n_p,rel = (n_s − n_c) z_s/z_p,
%   n_p = n_c − n_p,rel. The two meshes and the planet bearing are the design's own:
%   planet_stage with gbd.calc.planetary.legacyInputs of the inputs (both meshes
%   rated by iso6336_lite, rated and static, K_gamma on the load, the planet bearing by
%   planet_bearing); a planet mass given (mplanet_kg) sizes the bearing again with it.
%   planet_bearing fixes the load rating factor f_c at 88; here f_c follows the
%   roller diameter ratio γ = D_w/D_pw by ISO/TR 1281-1:2021, (34), with λν = 0.83 of its
%   Table 2 (the relation ISO 281:2007, Table 7 is built from), so C scales by f_c/88 and
%   both lives by (f_c/88)^(10/3). On a design's own set (gbd.calc.planetary.designSets:
%   the load sharing factor given at the design's table value and the planet mass from
%   the geometry) an info warning on brgDw gives the two ratios against the design's trace.
%   A stage that is not coaxial, or whose load sharing factor is empty at a planet count
%   the design's table does not hold, is not rated: its strength and bearing checks are
%   not evaluated and say why; a bearing that does not fit inside the planet (outer race
%   diameter zero or below) is not evaluated either, nor is the planet-ring mesh when
%   the ring's tip circle lies inside its base circle, when the ring's tip meets the
%   planet's root fillet (ring_root_form: the start of contact g_f on the planet's flank
%   at least at its root form point g_Ff, gbd.calc.gearpair.geometry with the ring's
%   tip; ISO 6336-1:2019, Clause 1 leaves such interference out) or when its contact
%   ratio is below 1; in these two cases its rows stay on the page for information. The
%   planet's bore is the bearing's outer race, so its rim below the root circle is h_rim:
%   the planet's root stress in both meshes takes the rim factor Y_B of ISO 6336-3:2019,
%   (68) with s_R/h_t = h_rim/(2.25 m) (1 from 1.2 on); below 0.5, where (68) does not
%   hold, the rim check is a finding and the planet's bending checks are not evaluated. The
%   ring's tip dar_mm left empty is that of the ring that is made (gbd.calc.planetary.
%   ringTip): the full addendum m (z_r − 2), which an unshifted ring would bury in the
%   planet's root fillet, shortened until the contact starts 0.025 m above it; the design's
%   sets leave it empty, and the summary says how much shorter the teeth are. A tip other than the full
%   addendum rates the planet-ring mesh again (its tip diameter and contact ratio). No
%   row carries a complex value.
%
%   Checks: assembly, coaxial, neighbour, post_gap, undercut_s, undercut_p, ring_tip,
%   ring_root_form, mesh_sweep (the overlap of the teeth over a mesh period,
%   gbd.calc.planetary.meshSweep, at most the tolerance of its polygons; on a coaxial stage
%   that assembles), rim (s_R/h_t at least 0.5);
%   S_H, S_F1, S_F2 of the sun-planet (_sp) and planet-ring (_pr) meshes and of their
%   static checks (_st) against SHmin and SFmin; v_sp (at most vmax_ms); L10_mis (at least L10req_h)
%   and s0 (at least s0min) of the planet bearing. Gear 1 of the sun-planet mesh is the
%   smaller of sun and planet, gear 1 of the planet-ring mesh the planet. A check whose
%   inputs are not valid is not evaluated and names them. The headline is the strength
%   margin, the smallest of the twelve ratios S/S_min and L/L_10,req, where L is the
%   shorter of L_10,mis and, where the clearance is given, L_nm (NaN while
%   one of them is not evaluated); the summary says whether the stage carries the load and
%   names the value nearest to its limit. Every finding has a warning on the field to change
%   that says which way and how far: a face width that is too small gets the width that meets
%   the limit (leastWidth), or the module where no width the page takes does; the bearing
%   life advice follows the load that governs it. The numbers of an advice are rounded to
%   the safe side (gbd.calc.shared.advised).
%   Every text comes from data/strings/planetary.csv.

S = gbd.calc.planetary.spec();
[warnings, bad] = gbd.calc.shared.checkInputs(in, S);
if isempty(in.play_um)                      % the life with tilt is not asked for: its inputs are not used
    warnings = warnings(~ismember({warnings.field}, {'case_tilt_mrad', 'Ec_MPa', 'nuc', 'T_brg_C', 'cleanliness'}));
end
STEEL = {'planet_steel', 'brg_steel_a'};
if ~strcmp(char(in.planet_steel), 'own')    % only a steel of one's own needs a number
    STEEL = STEEL(1);
    warnings = warnings(~strcmp({warnings.field}, 'brg_steel_a'));
    bad = bad(~strcmp(bad, 'brg_steel_a'));
end
label = struct();
range = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
    range.(d.id) = [d.lo, d.hi];
end

% the time shares of the mission add up to more than zero
if ~any(strcmp(bad, 'mission'))
    t = in.mission;
    if ~all(ismember({'share_pct', 'torque_pct'}, t.Properties.VariableNames))
        warnings(end + 1) = gbd.calc.warn('planetary_mission', 'mission', 'warning', ...
            say('planetary_mission_columns_msg'), say('planetary_mission_columns_action', label.mission));
        bad{end + 1} = 'mission';
    elseif sum(t.share_pct) <= 0
        warnings(end + 1) = warnOf('planetary_mission', 'mission', 'warning', {}, {label.mission});
        bad{end + 1} = 'mission';
    end
end

% the inputs used: each invalid one at its default, its checks not evaluated
p = gbd.calc.defaults(S);
for d = S.inputs
    if isfield(in, d.id) && ~any(strcmp(bad, d.id))
        p.(d.id) = in.(d.id);
    end
end
% a ring tip given lies inside the ring's reference circle (an addendum above zero)
if ~isempty(p.dar_mm) && ~any(ismember({'zr', 'm_mm'}, bad)) && p.dar_mm >= p.m_mm * p.zr
    warnings(end + 1) = warnOf('planetary_dar_range', 'dar_mm', 'error', {p.dar_mm, p.m_mm * p.zr}, ...
        {label.dar_mm, p.m_mm * p.zr});
    bad{end + 1} = 'dar_mm';
    p.dar_mm = [];
end
L = gbd.calc.planetary.legacyInputs(p);

TEETH = {'zs', 'zp', 'zr', 'Np'};
GEO = [TEETH, {'m_mm'}];
RATE = [GEO, {'b_mm', 'alphan_deg', 'Ts_Nm', 'Kgam', 'KA', 'Kv', 'KHb', 'KHa', 'ZE', ...
    'sHlim_MPa', 'sFlim_MPa', 'ringHeat', 'sHlimR_MPa', 'sFlimR_MPa', 'YMp', 'ZLvR', 'fZCa'}];
% an empty life factor comes from the load cycles of the mission
CYCLES = {'mission', 'L10req_h', 'ns_rpm'};
lifeInputs = @(id) [{id}, CYCLES(repmat(isempty(p.(id)), 1, 3))];
LIFE = [lifeInputs('ZNT'), lifeInputs('YNT'), {'Kst', 'ZNTst', 'YNTst', 'ZNTstR', 'YNTstR'}];
BRG = [GEO, {'b_mm', 'Ts_Nm', 'ns_rpm', 'Kgam', 'brgDw', 'brgPitch', 'brgLw', 'rim', ...
    'mplanet_kg', 'mission'}];
why = @(ids) inputReason(bad, ids, label);

% ---------------------------------------------------------------- geometry and speeds
zs = p.zs;
zp = p.zp;
zr = p.zr;
N = p.Np;
m = p.m_mm;
q = (zs + zr) / N;
coax = zr - zs - 2 * zp;
coaxial = coax == 0;
a = m * (zs + zp) / 2;
ds = zs * m;
dp = zp * m;
dap = m * (zp + 2);
gapOf = @(n) 2 * a * sin(pi ./ n) - dap;
gap = gapOf(N);
i = 1 + zr / zs;
nc = p.ns_rpm / i;
nrel = (p.ns_rpm - nc) * zs / zp;
zlim = floor(2 / sind(p.alphan_deg)^2);
% the ring's tip d_a,r: given, or the full addendum m (z_r − 2) shortened clear of
% the planet's root fillet (below, once the mesh's geometry is known); its tip circle has
% to lie outside its base circle, where the involute starts
darFull = m * (zr - 2);
dar = darFull;
darGiven = ~isempty(p.dar_mm);
if darGiven
    dar = p.dar_mm;
end
dbr = m * zr * cosd(p.alphan_deg);

% the stage is rated when it is coaxial and has its load sharing factor
kgamNeeded = ~any(strcmp(bad, 'Kgam')) && isempty(p.Kgam) && isnan(L.Kgam);
if kgamNeeded && isempty(why({'Np'}))
    warnings(end + 1) = warnOf('planetary_kgam_needed', 'Kgam', 'warning', {N}, ...
        {label.Kgam, range.Kgam(1), range.Kgam(2)});
end
stageWhy = {};
if isempty(why({'zs', 'zp', 'zr'})) && ~coaxial
    stageWhy = say('planetary_reason_coaxial');
elseif kgamNeeded
    stageWhy = say('planetary_reason_kgam', label.Kgam);
end
% the planet bearing fits inside the planet: an outer race above zero
Dor = m * (zp - 2.5 - 2 * p.rim);
fitWhy = {};
if isempty(why([GEO, {'rim'}])) && Dor <= 0
    warnings(end + 1) = warnOf('planetary_bearing_fit', 'zp', 'warning', {short(Dor, 0)}, ...
        {label.zp, floor(2.5 + 2 * p.rim) + 1});
    fitWhy = say('planetary_reason_fit');
end
% the planet's rim: its bore is the bearing's outer race, so the rim below the root
% circle is s_R = h_rim, against the tooth depth h_t = h_aP + h_fP = 2.25 m of the ISO 53 A
% rack. ISO 6336-3:2019, (68): Y_B = 1.6 ln(2.242 h_t/s_R) for 0.5 <= s_R/h_t < 1.2, 1 from
% 1.2 on; below 0.5 the relation does not hold and the planet's root is not rated. The
% planet is gear 1 of the sun-planet mesh when it is the smaller gear, and gear 1 of the
% planet-ring mesh.
sRht = p.rim / 2.25;
YB = 1;
if sRht < 1.2
    YB = 1.6 * log(2.242 / sRht);
end
rimWhy = why({'rim'});
if isempty(rimWhy) && sRht < 0.5
    rimWhy = say('planetary_reason_rim', short(sRht, 0.5));
end
planetGear = [1 + (zs <= zp), 1];
YX = gbd.calc.shared.sizeFactor(m);
% the planet-ring mesh: the ring's tip has to keep clear of the planet's root fillet.
% The contact starts on the planet's flank at g_f, on the line of action from its base
% tangent point, and the involute the rack cut reaches down to g_Ff (ISO 21771-1:2024,
% (79), (101), (256)); the ring's tip that meets it exactly is d_Na,r =
% sqrt((2 (a sin α_t + g_Ff))² + d_b,r²) ((82), (89)), never below the base circle and
% never above the reference circle. An unshifted ring with a full addendum meets the
% root fillet of a planet the ISO 53 A rack cut, so a ring tip left empty is the full
% addendum shortened clear of it with a margin (gbd.calc.planetary.ringTip). The mesh has an involute only
% with the ring's tip outside its base circle, and ISO 6336 holds for a contact ratio of
% at least 1. With interference or a contact ratio below 1 the mesh's rows stay on the
% page for information; its checks are not evaluated.
ringWhy = {};
ringRateWhy = {};
RING = {'zp', 'zr', 'm_mm', 'alphan_deg', 'dar_mm'};
Gpr = [];
dNa = NaN;
if isempty(why(RING(1:4)))
    pair = struct('z1', zp, 'z2', zr, 'mn', m, 'alpha_n', p.alphan_deg, 'beta', 0, 'b', p.b_mm, ...
        'x1', 0, 'x2', 0, 'internal', true, 'haP', 1, 'hfP', 1.25, 'rhofP', 0.38, 'aw', [], ...
        'da1', [], 'da2', []);
    [darClear, dNa, gFf] = gbd.calc.planetary.ringTip(zp, zr, m, p.alphan_deg);
    if ~darGiven
        dar = darClear;
    end
    if dar < dbr
        ringWhy = say('planetary_reason_ring_tip');
    elseif isempty(why(RING))
        pair.da2 = dar;
        Gpr = gbd.calc.gearpair.geometry(pair);
        Gpr.gFf1 = gFf;
        if Gpr.g_f1 < gFf
            ringRateWhy = say('planetary_reason_ring_root_form');
        elseif Gpr.eps_alpha < 1
            ringRateWhy = say('planetary_reason_ring_eps', short(Gpr.eps_alpha, 1));
        end
    end
end
if isempty(ringWhy) && ~isempty(why({'dar_mm'}))
    ringWhy = why({'dar_mm'});
end
gate = @(w) pick(w, stageWhy);
gateRing = @(w) pick(pick(gate(w), ringWhy), ringRateWhy);
gateBrg = @(w) pick(pick(w, stageWhy), fitWhy);

% ---------------------------------------------------------------- the design's stage
nanRating = struct('S_H', NaN, 'S_F1', NaN, 'S_F2', NaN);
R = {nanRating, nanRating; nanRating, nanRating};
brg = struct('L10_mission', NaN, 's0', NaN);
s = [];
if isempty(why(GEO)) && coaxial && ~isnan(L.Kgam)
    s = gbd.arch.stage.planetStage(zs, zp, zr, N, m, p.b_mm, p.Ts_Nm, p.ns_rpm, L);
    if ~isempty(Gpr) && dar ~= darFull
        % the planet-ring mesh rated again as planet_stage rates it, with the ring's tip
        % other than the full addendum: its tip diameter and contact ratio change, nothing
        % else
        [s.g_pr, s.r_pr, s.rs_pr] = gbd.calc.planetary.rateRing(s.g_pr, Gpr, Ts_planet(p), s.n_p_rel, L);
    end
    R = {realOrNaN(s.r_sp), realOrNaN(s.rs_sp); realOrNaN(s.r_pr), realOrNaN(s.rs_pr)};
    % the planet's rim below its root circle: Y_B on its root stress in both meshes,
    % rated and static (1 at s_R/h_t of at least 1.2, the design's rim of 3 modules)
    if YB ~= 1
        for j = 1:2
            k = planetGear(j);
            for c = 1:2
                R{j, c}.(sprintf('sigma_F%d', k)) = R{j, c}.(sprintf('sigma_F%d', k)) * YB;
                R{j, c}.(sprintf('S_F%d', k)) = R{j, c}.(sprintf('S_F%d', k)) / YB;
            end
        end
    end
    brg = s.brg;
    mp = s.m_planet;
    if ~isempty(p.mplanet_kg)
        Ftb = 2000 * p.Ts_Nm / N * L.Kgam / ds;
        brg = planet_bearing(dp, m, p.b_mm, Ftb, p.mplanet_kg, (ds + dp) / 2, s.n_c, s.n_p_rel, L);
        mp = p.mplanet_kg;
    end
    % f_c at the bearing's own γ in place of planet_bearing's flat 88: C ∝ f_c and
    % L_10 ∝ C^(10/3), at 100 % torque and over the mission alike
    brg.gamma = brg.D_w / brg.D_pw;
    brg.fc = rollerFc(brg.gamma);
    k = brg.fc / 88;
    brg.C = brg.C * k;
    brg.L10_100 = brg.L10_100 * k^(10/3);
    brg.L10_mission = brg.L10_mission * k^(10/3);
    brg = realOrNaN(brg);
end

% ---------------------------------------------------------------- rows
lyn = 'Lynwander, Gear Drive Systems, (9.1)–(9.3), 297–298';
dudley = 'Dudley, Handbook of Practical Gear Design and Manufacture, ';
rows = gbd.calc.row();
if isempty(why({'zs', 'zp', 'zr', 'ns_rpm'}))
    rows = [rows, row('n_c', 'n_c', nc, 'rpm', 'n_c', lyn), row('i', 'i', i, '–', 'i', lyn), ...
        row('n_p_rel', 'n_{p,rel}', nrel, 'rpm', 'n_p_rel', lyn), ...
        row('n_p_abs', 'n_p', nc - nrel, 'rpm', 'n_p_abs', lyn)];
end
if isempty(why(TEETH))
    rows = [rows, row('asm_q', '(z_{s} + z_{r})/N', q, '–', 'asm_q', ...
        [dudley '(22.1), 1076; Lynwander, Gear Drive Systems, 312–313']), ...
        row('coax_d', 'z_{r} - z_{s} - 2 z_{p}', coax, '–', 'coax_d', [dudley '(22.2), 1076'])];
end
iso = 'ISO 21771-1:2024, ';
if isempty(why(GEO))
    rows = [rows, row('a', 'a', a, 'mm', 'a', [iso '(69), x = 0']), ...
        row('d_s', 'd_s', ds, 'mm', 'd', [iso '(1)']), row('d_p', 'd_p', dp, 'mm', 'd', [iso '(1)']), ...
        row('d_r', 'd_r', zr * m, 'mm', 'd', [iso '(1)']), ...
        row('d_ap', 'd_{ap}', dap, 'mm', 'd_ap', [iso '(36); ISO 53:1998']), ...
        row('gap', 'g', gap, 'mm', 'gap', [dudley '(22.4), 1077'])];
    if darGiven
        rows(end + 1) = row('d_ar', 'd_{ar}', dar, 'mm', 'd_ar_given', 'ISO 21771-1:2024, 4.6');
    elseif isfinite(dNa)
        rows(end + 1) = row('d_ar', 'd_{ar}', dar, 'mm', 'd_ar', [iso '(36), (82), (89); ISO 53:1998']);
    end
    if isempty(why({'alphan_deg'}))
        rows(end + 1) = row('d_br', 'd_{br}', dbr, 'mm', 'd_br', [iso '4.4.2, (6)']);
    end
end
if ~isempty(Gpr)
    rows = [rows, row('dNf_p', 'd_{Nf,p}', Gpr.dNf1, 'mm', 'dNf_p', [iso '(79), (101)']), ...
        row('dFf_p', 'd_{Ff,p}', Gpr.dFf1, 'mm', 'dFf_p', [iso '(256)']), ...
        row('dNa_r', 'd_{Na,r}', dNa, 'mm', 'dNa_r', [iso '(82), (89)'])];
end
if isempty(why({'Np', 'Kgam'})) && ~isnan(L.Kgam)
    if isempty(p.Kgam)
        rows(end + 1) = row('Kgam_used', 'K_\gamma', L.Kgam, '–', 'Kgam_table', ...
            'NASA TM-105651 (N = 3); AGMA 6123-C16, Tab. 7 (N = 4, 5)');
    else
        rows(end + 1) = row('Kgam_used', 'K_\gamma', L.Kgam, '–', 'Kgam_entered', ...
            'ISO 6336-1:2019, 4.2.1');
    end
end
if isempty(why({'zs', 'm_mm', 'Np', 'Ts_Nm'}))
    rows(end + 1) = row('F_t', 'F_t', 2000 * p.Ts_Nm / (N * ds), 'N', 'F_t', ...
        'ISO 6336-1:2019, (1); Lynwander, Gear Drive Systems, 321–322');
end
vsp = pi * ds * (p.ns_rpm - nc) / 60000;
if isempty(why({'zs', 'zr', 'm_mm', 'ns_rpm'}))
    rows(end + 1) = row('v_sp', 'v_{sp}', vsp, 'm/s', 'v_sp', 'ISO 6336-1:2019, (4); Lynwander, Gear Drive Systems, 298');
end
names = gearNames(zs <= zp);
if ~isempty(s) && isempty(gate(why([RATE, LIFE])))
    rows = [rows, meshRows(s.g_sp, R{1, 1}, R{1, 2}, names(1, :))];
    if isempty(ringWhy)
        rows = [rows, meshRows(s.g_pr, R{2, 1}, R{2, 2}, names(2, :))];
    end
    rows = [rows, lifeRows(s.life, R(:, 1), [2 - (zs <= zp), 1 + (zs <= zp); 2 3], names, isempty(ringWhy))];
    if isempty(why({'rim'}))
        rows = [rows, row('sR_ht', 's_{R}/h_{t}', sRht, '–', 'sR_ht', 'ISO 6336-3:2019, (68); ISO 53:1998'), ...
            row('Y_B', 'Y_B', YB, '–', 'Y_B', 'ISO 6336-3:2019, (68)')];
    end
    rows(end + 1) = row('Y_X', 'Y_X', YX, '–', 'Y_X', 'ISO 6336-3:2019, YX');
end
if ~isempty(s) && isempty(gateBrg(why([BRG, {'Kst', 'kos'}])))
    rows = [rows, bearingRows(brg, mp)];
    if isfield(L, 'a_steel') && isfinite(L.a_steel.planet)
        t = gbd.calc.bearing.steelText(in.planet_steel, 'roller', in.brg_steel_a);
        rows(end + 1) = gbd.calc.row('a_S', say('planetary_r_a_S'), 'a_S', L.a_steel.planet, '–', t.method, t.source);
    end
end
% the life with tilt, clearance and oil, where the clearance is given
TILT = [BRG, {'play_um', 'case_tilt_mrad', 'Ec_MPa', 'nuc', 'T_brg_C', 'cleanliness', 'L10req_h'}, STEEL];
tilted = ~isempty(p.play_um) || any(strcmp(bad, 'play_um'));
lifeTilt = NaN;
tiltNote = {'', ''};
if tilted && ~isempty(s) && isempty(gateBrg(why(TILT))) && p.Ts_Nm > 0
    [more, lifeTilt, tiltNote] = gbd.calc.planetary.tiltLife(s, brg, p, L);
    rows = [rows, more];
end

% ---------------------------------------------------------------- checks
checks = gbd.calc.check();
whyA = why({'zs', 'zr', 'Np'});
if isempty(whyA)
    checks(end + 1) = rule('assembly', abs(q - round(q)) < 1e-9, q, NaN, say('planetary_reason_assembly', short(q, round(q))));
else
    checks(end + 1) = rule('assembly', [], NaN, NaN, whyA);
end
whyC = why({'zs', 'zp', 'zr'});
if isempty(whyC)
    checks(end + 1) = rule('coaxial', coaxial, coax, 0, say('planetary_reason_coaxial_rule', coax));
else
    checks(end + 1) = rule('coaxial', [], NaN, 0, whyC);
end
% the least clearance keeps an allowance whatever c_min is (assumption of the app)
checks(end + 1) = limit('neighbour', say('planetary_chk_neighbour'), gap, ...
    max([p.cmin * m, 0.5 * m, 2]), 'mm', 'min', ...
    why({'zs', 'zp', 'Np', 'm_mm', 'cmin'}));
checks(end + 1) = limit('post_gap', say('planetary_chk_post_gap'), gap, p.gpostmin_mm, 'mm', 'min', ...
    why({'zs', 'zp', 'Np', 'm_mm', 'gpostmin_mm'}));
checks(end + 1) = limit('undercut_s', say('planetary_chk_undercut_s'), zs, zlim, '–', 'min', ...
    why({'zs', 'alphan_deg'}));
checks(end + 1) = limit('undercut_p', say('planetary_chk_undercut_p'), zp, zlim, '–', 'min', ...
    why({'zp', 'alphan_deg'}));
checks(end + 1) = limit('ring_tip', say('planetary_chk_ring_tip'), dar, dbr, 'mm', 'min', ...
    why(RING));
if isempty(Gpr)
    checks(end + 1) = limit('ring_root_form', say('planetary_chk_ring_root_form'), NaN, NaN, 'mm', ...
        'min', pick(why(RING), say('planetary_reason_ring_tip')));
else
    checks(end + 1) = limit('ring_root_form', say('planetary_chk_ring_root_form'), Gpr.g_f1, ...
        Gpr.gFf1, 'mm', 'min', {});
end
whySweep = pick(whyC, why([{'zs', 'Np'}, RING]));
sweep = struct('area_mm2', NaN, 'tol_mm2', NaN, 'pair', '');
if isempty(whySweep) && ~coaxial
    whySweep = say('planetary_reason_coaxial');
elseif isempty(whySweep) && abs(q - round(q)) >= 1e-9
    whySweep = say('planetary_reason_sweep_assembly');
elseif isempty(whySweep)
    sweep = sweepOf(struct('zs', zs, 'zp', zp, 'zr', zr, 'N', N, 'm', m, 'alpha_n', p.alphan_deg, ...
        'dar', dar));
end
checks(end + 1) = limit('mesh_sweep', say('planetary_chk_mesh_sweep'), sweep.area_mm2, sweep.tol_mm2, ...
    'mm²', 'max', whySweep);
tags = {'sp', 'pr'};
gates = {gate, gateRing};
% a sun torque of zero: the safeties and lives have no bound (∞), not evaluated
noLoad = p.Ts_Nm == 0;
for j = 1:2
    t = tags{j};
    whyH = gates{j}(why([RATE, lifeInputs('ZNT'), {'SHmin'}]));
    whyF = gates{j}(why([RATE, lifeInputs('YNT'), {'SFmin'}]));
    whyHst = gates{j}(why([RATE, {'Kst', 'ZNTst', 'ZNTstR', 'SHmin'}]));
    whyFst = gates{j}(why([RATE, {'Kst', 'YNTst', 'YNTstR', 'SFmin'}]));
    % the planet's root also needs its rim inside the relation of Y_B
    whyFk = {whyF, whyF};
    whyFstk = {whyFst, whyFst};
    whyFk{planetGear(j)} = pick(whyF, rimWhy);
    whyFstk{planetGear(j)} = pick(whyFst, rimWhy);
    mesh = say(['planetary_mesh_' t]);
    [r, rs] = R{j, :};
    checks = [checks, ...
        limit(['S_H_' t], say('planetary_enough_S_H', mesh), r.S_H, p.SHmin, '–', 'min', whyH, ...
            noLoad), ...
        limit(['S_F1_' t], say('planetary_enough_S_F', names{j, 1}, mesh), r.S_F1, p.SFmin, '–', ...
            'min', whyFk{1}, noLoad), ...
        limit(['S_F2_' t], say('planetary_enough_S_F', names{j, 2}, mesh), r.S_F2, p.SFmin, '–', ...
            'min', whyFk{2}, noLoad), ...
        limit(['S_H_' t '_st'], say('planetary_enough_S_H_st', mesh), rs.S_H, p.SHmin, '–', 'min', ...
            whyHst, noLoad), ...
        limit(['S_F1_' t '_st'], say('planetary_enough_S_F_st', names{j, 1}, mesh), rs.S_F1, p.SFmin, ...
            '–', 'min', whyFstk{1}, noLoad), ...
        limit(['S_F2_' t '_st'], say('planetary_enough_S_F_st', names{j, 2}, mesh), rs.S_F2, p.SFmin, ...
            '–', 'min', whyFstk{2}, noLoad)]; %#ok<AGROW>
end
checks(end + 1) = limit('rim', say('planetary_chk_rim'), sRht, 0.5, '–', 'min', why({'rim'}));
checks(end + 1) = limit('v_sp', say('planetary_chk_v_sp'), vsp, p.vmax_ms, 'm/s', 'max', ...
    why({'zs', 'zr', 'm_mm', 'ns_rpm', 'vmax_ms'}));
need = gbd.arch.stage.leastL10(L);          % L_10,mis knows nothing of the steel: it counts here
checks(end + 1) = limit('L10_mis', say('planetary_chk_L10_mis'), brg.L10_mission, need, 'h', ...
    'min', gateBrg(why([BRG, {'L10req_h'}, STEEL])), noLoad);
if need ~= p.L10req_h && ~strcmp(checks(end).state, 'not_evaluated')
    t = say('planetary_note_steel', p.L10req_h, short(p.L10req_h / need));
    checks(end).reason_tr = strtrim([char(checks(end).reason_tr) ' ' t{1}]);
    checks(end).reason_en = strtrim([char(checks(end).reason_en) ' ' t{2}]);
end
if tilted
    checks(end + 1) = limit('Lnm', say('planetary_chk_Lnm'), lifeTilt, p.L10req_h, 'h', 'min', ...
        gateBrg(why(TILT)), noLoad);
    if ~strcmp(checks(end).state, 'not_evaluated')
        checks(end).reason_tr = strtrim([char(checks(end).reason_tr) ' ' tiltNote{1}]);
        checks(end).reason_en = strtrim([char(checks(end).reason_en) ' ' tiltNote{2}]);
    end
else
    checks(end).reason_tr = strtrim([char(checks(end).reason_tr) ' ' gbd.ui.str('planetary_note_no_tilt', 'tr')]);
    checks(end).reason_en = strtrim([char(checks(end).reason_en) ' ' gbd.ui.str('planetary_note_no_tilt', 'en')]);
end
checks(end + 1) = limit('s0', say('planetary_chk_s0'), brg.s0, p.s0min, '–', 'min', ...
    gateBrg(why([BRG, {'Kst', 'kos', 's0min'}])), noLoad);
state = @(id) checks(strcmp({checks.id}, id)).state;

% ---------------------------------------------------------------- warnings on the result
% fixing coaxiality changes the teeth, so the assembly advice waits for it to pass; a
% coaxial stage has z_s + z_r = 2 (z_s + z_p), so two planets always assemble. While
% coaxiality is a finding or not evaluated, the assembly finding gives its reason only.
% The counts it advises also keep the clearance between neighbouring planets, when those
% checks are evaluated.
G = checks(ismember({checks.id}, {'neighbour', 'post_gap'}));
judged = ~strcmp({G.state}, 'not_evaluated');
if strcmp(state('assembly'), 'finding') && strcmp(state('coaxial'), 'pass')
    total = zs + zr;
    n = range.Np(1):range.Np(2);
    n = n(mod(total, n) == 0);
    if any(judged)
        n = n(gapOf(n) >= max([G(judged).limit]));
    end
    if isempty(n)
        % two planets always assemble a coaxial stage; their clearance gapOf(2) =
        % m (zs + zp) - m (zp + 2) = m (zs - 2) keeps the limit from about 2 + limit/m
        % sun teeth on: the least whole number that does, by the check's own formula
        need = max([G(judged).limit]);
        gap2 = @(z) 2 * (m * (z + zp) / 2) * sin(pi / 2) - dap;
        z = floor(2 + need / m) - 1:ceil(2 + need / m) + 1;
        zsMin = z(find(gap2(z) >= need, 1));
        action = say('planetary_assembly_none_action', label.Np, total, zsMin);
    else
        action = say('planetary_assembly_action', label.Np, listOf(n), total);
    end
    warnings(end + 1) = gbd.calc.warn('planetary_assembly', 'Np', 'warning', ...
        say('planetary_assembly_msg', short(q, round(q))), action);
end
if strcmp(state('coaxial'), 'finding')
    target = zs + 2 * zp;
    way = 'down';
    if zr < target
        way = 'up';
    end
    warnings(end + 1) = gbd.calc.warn('planetary_coaxial', 'zr', 'error', ...
        say('planetary_coaxial_msg', zr, target), say(['planetary_coaxial_' way '_action'], label.zr, target));
end
if any(strcmp({G.state}, 'finding'))
    need = max([G(judged).limit]);
    n = range.Np(1):N - 1;
    n = n(gapOf(n) >= need);
    % prefer a count that also assembles; else the largest that only fits
    both = n(mod(zs + zr, n) == 0);
    if isempty(n)
        action = say('planetary_neighbour_none_action', label.Np);
    elseif ~isempty(both)
        action = say('planetary_neighbour_action', label.Np, max(both));
    else
        action = say('planetary_neighbour_action', label.Np, max(n));
    end
    msg = say('planetary_neighbour_msg', short(gap, need), need);
    if gap < 0
        msg = say('planetary_neighbour_overlap_msg', short(-gap), need);
    end
    warnings(end + 1) = gbd.calc.warn('planetary_neighbour', 'Np', 'warning', msg, action);
end
% a ring's tip given inside its base circle: d_Na,r lies outside it
if strcmp(state('ring_tip'), 'finding')
    warnings(end + 1) = warnOf('planetary_ring_tip', 'dar_mm', 'warning', {dar, dbr}, ...
        {label.dar_mm, tenth(dNa, 'up')});
end
if strcmp(state('ring_root_form'), 'finding')
    % the ring's tip that meets the planet's root form circle exactly: g_f = g_Ff,
    % d_Na,r = sqrt((2 (a sin α_t + g_Ff))² + d_b,r²) (ISO 21771-1:2024, (82), (89)); the
    % addendum comes down by half the difference of the tip diameters, from the one shown
    [least, shown] = tenth(dNa, 'up');
    warnings(end + 1) = warnOf('planetary_ring_root_form', 'dar_mm', 'warning', {dar, least}, ...
        {label.dar_mm, least, short((shown - dar) / 2)});
end
if ~isempty(Gpr) && Gpr.g_f1 >= Gpr.gFf1 && Gpr.eps_alpha < 1
    % the ring's tip that gives ε_α = 1: e_r = e_p + a sin α_t − p_bt ((94), (113))
    e1 = sqrt(Gpr.da1^2 - Gpr.db1^2) / 2;
    e2 = e1 + Gpr.aw * sin(Gpr.alpha_wt) - pi * m * cos(Gpr.alpha_t);
    warnings(end + 1) = gbd.calc.warn('planetary_ring_eps', 'dar_mm', 'warning', ...
        say('planetary_ring_eps_msg', short(Gpr.eps_alpha, 1)), ...
        say('planetary_ring_eps_action', label.dar_mm, tenth(2 * sqrt((Gpr.db2 / 2)^2 + e2^2), 'down'), ...
        tenth(dNa, 'up')));
end
% an overlap of teeth: the neighbour, ring tip and root form warnings above name its cause;
% one that none of them explains gets a warning of its own
if strcmp(state('mesh_sweep'), 'finding') && ~any(strcmp({G.state}, 'finding')) && ...
        ~any(strcmp({state('ring_tip'), state('ring_root_form')}, 'finding'))
    warnings(end + 1) = warnOf('planetary_mesh_sweep', 'zs', 'warning', {short(sweep.area_mm2)}, ...
        {label.zs, label.zp, label.dar_mm});
end
U = {'undercut_s', 'zs', zs, 'planetary_name_sun'; 'undercut_p', 'zp', zp, 'planetary_name_planet'};
for k = 1:2
    if strcmp(state(U{k, 1}), 'finding')
        warnings(end + 1) = warnOf('planetary_undercut', U{k, 2}, 'warning', ...
            {say(U{k, 4}), U{k, 3}, zlim}, {label.(U{k, 2}), zlim}); %#ok<AGROW>
    end
end
if strcmp(state('rim'), 'finding')
    % s_R/h_t = 0.5 at h_rim = 0.5 · 2.25 = 1.125 modules
    warnings(end + 1) = warnOf('planetary_rim', 'rim', 'warning', {short(sRht, 0.5)}, ...
        {label.rim, gbd.calc.shared.advised(1.125, 'up')});
end
S12 = checks(ismember({checks.id}, strengthIds()) & strcmp({checks.state}, 'finding'));
if ~isempty(S12)
    % the pitting safety grows with the square root of the face width, the root safety with
    % the width and the change of K_Fβ (the exponent N_F of ISO 6336-1:2019, (71))
    [~, worst] = min([S12.value] ./ [S12.limit]);
    c = S12(worst);
    kind = 'F';
    if startsWith(c.id, 'S_H')
        kind = 'H';
    end
    hb = 2.25 * m / p.b_mm;
    NF = @(k) 1 / (1 + hb / k + (hb / k)^2);
    grown = @(k, km) min([S12.value] ./ [S12.limit] .* km .* ...
        (startsWith({S12.id}, 'S_H') * sqrt(k) + startsWith({S12.id}, 'S_F') * k * p.KHb^(NF(1) - NF(k))));
    warnings(end + 1) = widthWarning('planetary_strength', say(['planetary_strength_' kind '_msg'], ...
        valueName(c.id, 'planetary_r_', zs <= zp), short(c.value, c.limit), c.limit), grown, ...
        p.b_mm, range.b_mm(2), label, {});
end
if strcmp(state('v_sp'), 'finding')
    % the pitch line velocity is proportional to the module at given teeth and speed,
    % and to the sun's speed at a given module; the advice rounds down (to 0.01 mm, to
    % 1 rpm), so the value it names passes. Below the smallest module the page takes,
    % the advice turns to the speed.
    mv = floor(100 * m * p.vmax_ms / vsp) / 100;
    if mv >= range.m_mm(1)
        warnings(end + 1) = warnOf('planetary_v_sp', 'm_mm', 'warning', {short(vsp, p.vmax_ms), p.vmax_ms}, ...
            {label.m_mm, mv});
    else
        warnings(end + 1) = gbd.calc.warn('planetary_v_sp', 'ns_rpm', 'warning', ...
            say('planetary_v_sp_msg', short(vsp, p.vmax_ms), p.vmax_ms), ...
            say('planetary_v_sp_speed_action', label.ns_rpm, ...
            gbd.calc.shared.advised(p.ns_rpm * p.vmax_ms / vsp, 'down'), ...
            label.m_mm, range.m_mm(1)));
    end
end
% the loads of the planet bearing at kb times the face width and km times the module: the
% force of the teeth falls with the module, the centrifugal force grows with the width (the
% mass of the planet, when it comes from the geometry) and with the module (that mass and the
% radius of the carrier)
own = isempty(p.mplanet_kg);
heavier = @(kb, km) kb^own * km^(1 + 2 * own);
if any(strcmp({state('L10_mis'), state('s0')}, 'finding'))
    makeLighter = say('planetary_bearing_centrifugal_action', label.mplanet_kg, short(mp), label.ns_rpm);
end
if strcmp(state('L10_mis'), 'finding')
    % C ∝ L_w^(7/9) D_w^(29/27) ∝ b^(7/9) m^(29/27), and L_10 ∝ (C/P)^(10/3)
    damage = @(kb, km) sum(L.mission(:, 1) .* hypot(brg.F_gear * L.mission(:, 2) / km, ...
        brg.F_c * heavier(kb, km)).^(10/3));
    life = @(kb, km) brg.L10_mission / need * (kb^(7/9) * km^(29/27))^(10/3) * damage(1, 1) / damage(kb, km);
    if life(1.01, 1) > life(1, 1)
        warnings(end + 1) = widthWarning('planetary_bearing_life', say('planetary_bearing_life_msg', ...
            short(brg.L10_mission, need), ceil(need)), life, p.b_mm, range.b_mm(2), label, makeLighter);
    else
        warnings(end + 1) = gbd.calc.warn('planetary_bearing_centrifugal', 'mplanet_kg', 'warning', ...
            say('planetary_bearing_centrifugal_msg', short(brg.L10_mission, need), ceil(need), ...
            short(brg.F_c), short(brg.F_gear)), makeLighter);
    end
end
if strcmp(state('s0'), 'finding')
    % C0 ∝ L_w D_w ∝ b m
    P0 = @(kb, km) hypot(p.Kst * brg.F_gear / km, p.kos^2 * brg.F_c * heavier(kb, km));
    warnings(end + 1) = widthWarning('planetary_s0', say('planetary_s0_msg', short(brg.s0, p.s0min), ...
        p.s0min), @(kb, km) brg.s0 / p.s0min * kb * km * P0(1, 1) / P0(kb, km), p.b_mm, range.b_mm(2), ...
        label, makeLighter);
end
% the note on the design's flat f_c = 88 matters where the inputs are a design's own
% stage: designSets gives its load sharing factor and the clearance of its bearings and
% leaves the planet mass to the geometry, as the design rates it. A design with another
% factor than the table's is known by the clearance
designSet = ~isempty(p.Kgam) && isempty(p.mplanet_kg) && isempty(why({'Np', 'Kgam'})) ...
    && (p.Kgam == designKgam(N) || tilted);
if any(strcmp({rows.id}, 'fc')) && designSet && isfinite(brg.L10_mission)
    k = (brg.fc / 88)^(10/3);
    warnings(end + 1) = warnOf('planetary_fc_design', 'brgDw', 'info', {short(brg.L10_mission), ...
        short(brg.L10_mission / k), short(brg.gamma), short(brg.fc), short(brg.fc / 88, 1), short(k, 1)}, {});
end

% ---------------------------------------------------------------- headline and summary
H = checks(ismember({checks.id}, [strengthIds(), {'L10_mis'}]));
if tilted && ~(isfinite(lifeTilt) && lifeTilt > brg.L10_mission)
    H(strcmp({H.id}, 'L10_mis')) = checks(strcmp({checks.id}, 'Lnm'));  % the shorter of the two lives
    H(strcmp({H.id}, 'Lnm')).id = 'L10_mis';
end
ratio = [H.value] ./ [H.limit];
margin = NaN;
if ~any(strcmp({H.state}, 'not_evaluated'))
    margin = min(ratio);
end
out.headline = gbd.calc.shared.headline(say('planetary_headline'), margin, '–', checks, {'min', 1});
if ~isnan(margin)
    t = summaryOf(H, checks, zs <= zp);
    if ~darGiven && dar > darFull
        t = strcat(t, {' '}, say('planetary_summary_ring', (dar - darFull) / 2, dar));
    end
else
    first = H(find(strcmp({H.state}, 'not_evaluated'), 1));
    t = say('planetary_summary_none', {first.reason_tr, first.reason_en});
end
out.summary_tr = t{1};
out.summary_en = t{2};
for k = 1:numel(rows)
    if ~isreal(rows(k).value)
        rows(k).value = NaN;               % never a complex value on the page
    end
end
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = {};
out.zero_load = noLoad;
if isempty(why(GEO))
    out.figures = {@(ax, lang) drawLayout(ax, lang, zs, zp, zr, N, m, gap)};
end
end

% ---------------------------------------------------------------- rows

function R = meshRows(g, r, rs, names)
% The rows of a mesh of geometry g, rating r and static rating rs; names {gear 1, gear 2}
% ({tr, en} each); the row ids carry the mesh tag, sp or pr.
t = 'sp';
mesh = 'planetary_mesh_sp';
if g.internal
    t = 'pr';
    mesh = 'planetary_mesh_pr';
end
M = say(mesh);
% the root model of the design: sizing/iso6336_lite.m, of the DIN 3990-3 method C type
design = 'DIN 3990-3, C (YFS·Yε)';
iso2 = 'ISO 6336-2:2019, ';
list = {
    'eps_alpha', '\epsilon_\alpha',   g.eps_alpha,  '–',   'eps_alpha', {M},             'ISO 21771-1:2024, (94), (113)'
    'Z_H',       'Z_H',               r.Z_H,        '–',   'Z_H',       {M},             [iso2 '(16)']
    'Z_eps',     'Z_\epsilon',        r.Z_eps,      '–',   'Z_eps',     {M},             [iso2 '(29)–(31)']
    'Z_B',       'Z_B',               r.Z_B,        '–',   'Z_BD',      {names{1}, M},   [iso2 '(17)–(23)']
    'Z_D',       'Z_D',               r.Z_D,        '–',   'Z_BD',      {names{2}, M},   [iso2 '(17)–(23)']
    'sigma_H',   '\sigma_H',          r.sigma_H,    'MPa', 'sigma_H',   {M},             [iso2 '(3)–(5)']
    'S_H',       'S_H',               r.S_H,        '–',   'S_H',       {M},             [iso2 '(1), (2), (6)']
    'K_Fbeta',   'K_{F\beta}',        r.K_Fbeta,    '–',   'K_Fbeta',   {M},             'ISO 6336-1:2019, (71), (72)'
    'Y_eps',     'Y_\epsilon',        r.Y_eps,      '–',   'Y_eps',     {M},             design
    'Y_FS1',     'Y_{FS1}',           r.Y_FS1,      '–',   'Y_FS',      {names{1}, M},   design
    'Y_FS2',     'Y_{FS2}',           r.Y_FS2,      '–',   'Y_FS',      {names{2}, M},   design
    'sigma_F1',  '\sigma_{F1}',       r.sigma_F1,   'MPa', 'sigma_F',   {names{1}, M},   design
    'sigma_F2',  '\sigma_{F2}',       r.sigma_F2,   'MPa', 'sigma_F',   {names{2}, M},   design
    'S_F1',      'S_{F1}',            r.S_F1,       '–',   'S_F_YX',    {names{1}, M},   'ISO 6336-3:2019, (1), (5)'
    'S_F2',      'S_{F2}',            r.S_F2,       '–',   'S_F_YX',    {names{2}, M},   'ISO 6336-3:2019, (2), (5)'
    'S_H_st',    'S_{H,st}',          rs.S_H,       '–',   'S_H_st',    {M},             [iso2 '(1), (2)']
    'S_F1_st',   'S_{F1,st}',         rs.S_F1,      '–',   'S_F_st',    {names{1}, M},   'ISO 6336-3:2019, (1), (5)'
    'S_F2_st',   'S_{F2,st}',         rs.S_F2,      '–',   'S_F_st',    {names{2}, M},   'ISO 6336-3:2019, (2), (5)'
    };
R = gbd.calc.row();
for k = 1:size(list, 1)
    [id, symbol, value, unit, method, args, source] = list{k, :};
    labelKey = ['planetary_r_' id];
    switch id
        case {'Z_B', 'Z_D'}
            labelKey = 'planetary_r_Z_BD';
        case {'Y_FS1', 'Y_FS2'}
            labelKey = 'planetary_r_Y_FS';
        case {'sigma_F1', 'sigma_F2'}
            labelKey = 'planetary_r_sigma_F';
        case {'S_F1', 'S_F2'}
            labelKey = 'planetary_r_S_F';
        case {'S_F1_st', 'S_F2_st'}
            labelKey = 'planetary_r_S_F_st';
    end
    rowId = [id '_' t];
    if endsWith(id, '_st')
        rowId = [extractBefore(id, '_st') '_' t '_st'];
    end
    R(end + 1) = gbd.calc.row(rowId, say(labelKey, args{:}), symbol, value, unit, ...
        say(['planetary_m_' method]), source); %#ok<AGROW>
end
end

function R = lifeRows(life, r, gears, names, ring)
% The rows of the life factors life (gbd.arch.stage.planetLife: sun, planet, ring) and, where
% they are not those of the rated torque for the whole life, of the safety factors with the
% latter. r {sp; pr} the ratings, gears the two gears of each mesh in life, names their
% names, ring: whether the planet-ring mesh is rated.
R = gbd.calc.row();
who = {'s', 'sun'; 'p', 'planet'; 'r', 'ring'};
for k = 1:2 + ring
    name = say(['planetary_gear_' who{k, 2}]);
    R(end + 1) = gbd.calc.row(['Z_NT_' who{k, 1}], say('planetary_r_Z_NT', name), ['Z_{NT,' who{k, 1} '}'], ...
        life.Z(k), '–', say('planetary_m_Z_NT'), 'ISO 6336-2:2019, Table 5; ISO 6336-6:2019, 5.1'); %#ok<AGROW>
    R(end + 1) = gbd.calc.row(['Y_NT_' who{k, 1}], say('planetary_r_Y_NT', name), ['Y_{NT,' who{k, 1} '}'], ...
        life.Y(k), '–', say('planetary_m_Y_NT'), 'ISO 6336-3:2019, Table 3; ISO 6336-6:2019, 5.1'); %#ok<AGROW>
end
if all([life.Z == life.Zfull, life.Y == life.Yfull])
    return
end
tags = {'sp', 'pr'};
for j = 1:1 + ring
    f = gbd.arch.stage.fullRating(r{j}, life, gears(j, :));
    mesh = say(['planetary_mesh_' tags{j}]);
    R(end + 1) = gbd.calc.row(['S_H_full_' tags{j}], say('planetary_r_S_H_full', mesh), 'S_{H,full}', f.S_H, '–', ...
        say('planetary_m_full'), 'ISO 6336-2:2019, (1), (2), (6)'); %#ok<AGROW>
    for k = 1:2
        n = sprintf('%d', k);
        R(end + 1) = gbd.calc.row(['S_F' n '_full_' tags{j}], say('planetary_r_S_F_full', names{j, k}, mesh), ...
            ['S_{F' n ',full}'], f.(['S_F' n]), '–', say('planetary_m_full'), 'ISO 6336-3:2019, (1), (2), (5)'); %#ok<AGROW>
    end
end
end

function R = bearingRows(b, mp)
% The rows of the planet bearing b (planet_bearing) and the planet mass mp.
model = 'GearboxDesigner (ISO/TR 1281-1:2021)';
lyn = 'Lynwander, Gear Drive Systems, 320–322';
list = {
    'D_or',     'D_{or}',       b.D_or,         'mm',     model
    'D_w',      'D_w',          b.D_w,          'mm',     model
    'D_pw',     'D_{pw}',       b.D_pw,         'mm',     model
    'gamma_brg', '\gamma',     b.gamma,        '–',      'ISO 281:2007, 7.1.1, Table 7'
    'fc',       'f_c',          b.fc,           '–',      'ISO/TR 1281-1:2021, 6.5, (34), Table 2'
    'Z_w',      'Z',            b.Z,            '–',      model
    'L_w',      'L_w',          b.L_w,          'mm',     model
    'd_pin',    'd_{pin}',      b.d_pin,        'mm',     model
    'C',        'C',            b.C,            'N',      'ISO 281:2007, 7.1.1, (13)'
    'C0',       'C_0',          b.C0,           'N',      'ISO 76:2006, 7.1.1, (12)'
    'F_gear',   'F_{gear}',     b.F_gear,       'N',      lyn
    'F_c',      'F_c',          b.F_c,          'N',      lyn
    'P100',     'P_{100}',      b.P100,         'N',      lyn
    'L10_100',  'L_{10,100}',   b.L10_100,      'h',      'ISO 281:2007, 7.3.1, (16)'
    'L10_mis',  'L_{10,mis}',   b.L10_mission,  'h',      'ISO 281:2007, (16); Palmgren–Miner'
    's0',       's_0',          b.s0,           '–',      'ISO 76:2006, 9.1, (19)'
    'DN',       'DN',           b.DN,           'mm·rpm', model
    'm_planet', 'm_p',          mp,             'kg',     model
    };
R = gbd.calc.row();
for k = 1:size(list, 1)
    [id, symbol, value, unit, source] = list{k, :};
    R(end + 1) = row(id, symbol, value, unit, id, source); %#ok<AGROW>
end
end

function r = row(id, symbol, value, unit, method, source)
% A row of id: its label planetary_r_<id> and method planetary_m_<method>.
r = gbd.calc.row(id, say(['planetary_r_' id]), symbol, value, unit, ...
    say(['planetary_m_' method]), source);
end

function names = gearNames(sunFirst, key)
% The gear names {tr, en} of the two meshes: row 1 the sun-planet mesh (gear 1 the
% smaller of sun and planet), row 2 the planet-ring mesh (the planet, then the ring). key
% the start of their dictionary rows: planetary_gear_ (güneş, the default) or planetary_of_
% (güneşin).
if nargin < 2
    key = 'planetary_gear_';
end
sun = say([key 'sun']);
planet = say([key 'planet']);
names = {sun, planet; planet, say([key 'ring'])};
if ~sunFirst
    names(1, :) = {planet, sun};
end
end

% ---------------------------------------------------------------- checks and warnings

function c = limit(id, lbl, value, lim, unit, sense, why, zeroLoad)
% The check id of value against lim (gbd.calc.shared.limitCheck); not evaluated, with
% the reason why ({tr, en}), while why is given, and for a value that is not a number;
% zeroLoad true for a safety or life without load.
if nargin < 8
    zeroLoad = false;
end
if ~isempty(why)
    value = NaN;
    lim = NaN;
end
c = gbd.calc.shared.limitCheck(id, lbl, value, lim, unit, sense, pick(why, say('planetary_reason_nan')), ...
    zeroLoad);
end

function r = sweepOf(stage)
% gbd.calc.planetary.meshSweep of the stage; the last stage and its result are kept, as
% most inputs of the page do not change the teeth.
persistent last kept
if isempty(kept) || ~isequal(last, stage)
    kept = gbd.calc.planetary.meshSweep(stage);
    last = stage;
end
r = kept;
end

function c = rule(id, ok, value, lim, reason)
% The check id of a condition: pass when ok is true, a finding when it is false, not
% evaluated when it is empty; reason ({tr, en}) states the rule or why it is not
% evaluated.
state = 'not_evaluated';
if isequal(ok, true)
    state = 'pass';
elseif isequal(ok, false)
    state = 'finding';
end
c = gbd.calc.check(id, say(['planetary_chk_' id]), state, value, lim, '–', reason);
end

function w = warnOf(code, field, severity, msgArgs, actionArgs)
% The warning code on field: its message <code>_msg and action <code>_action, each with
% its arguments (gbd.calc.shared.say).
w = gbd.calc.warn(code, field, severity, say([code '_msg'], msgArgs{:}), ...
    say([code '_action'], actionArgs{:}));
end

function why = inputReason(bad, ids, label)
% The reason, {tr, en}, of a check that needs the inputs ids while those of them in bad
% are invalid, naming their labels; {} when none of them is.
names = bad(ismember(bad, ids));
why = {};
if isempty(names)
    return
end
tr = cellfun(@(id) label.(id){1}, names, 'UniformOutput', false);
en = cellfun(@(id) label.(id){2}, names, 'UniformOutput', false);
why = say('planetary_reason_inputs', {strjoin(tr, ', '), strjoin(en, ', ')});
end

function ids = strengthIds()
% The ids of the twelve strength checks.
ids = {};
for t = {'sp', 'pr'}
    for name = {'S_H_', 'S_F1_', 'S_F2_'}
        ids = [ids, {[name{1} t{1}], [name{1} t{1} '_st']}]; %#ok<AGROW>
    end
end
end

function t = listOf(n)
% The numbers n as a list in each language, {tr, en}: "2, 3 ya da 4", "2, 3 or 4".
t = cell(1, 2);
langs = {'tr', 'en'};
for j = 1:2
    words = arrayfun(@(x) gbd.ui.fmt(x, langs{j}), n, 'UniformOutput', false);
    t{j} = words{end};
    if numel(words) > 1
        t{j} = sprintf('%s %s %s', strjoin(words(1:end - 1), ', '), ...
            gbd.ui.str('planetary_or', langs{j}), words{end});
    end
end
end

function why = pick(first, fallback)
% first when it is given, otherwise fallback.
why = first;
if isempty(why)
    why = fallback;
end
end

function t = say(key, varargin)
% The dictionary text key in both languages with its arguments (gbd.calc.shared.say).
t = gbd.calc.shared.say(key, varargin{:});
end

function fc = rollerFc(gamma)
% The load rating factor f_c of a radial roller bearing at γ = D_we cos α/D_pw:
% ISO/TR 1281-1:2021, 6.5, (34), with 0.483 B_1 = 551.13373 (C in newtons) and
% λν = 0.83 (its Table 2), the relation ISO 281:2007, Table 7 is computed from.
q = (1 - gamma) ./ (1 + gamma);
fc = 551.13373 * 0.377 * 0.83 * gamma.^(2/9) .* (1 - gamma).^(29/27) ./ (1 + gamma).^(1/4) ...
    .* (1 + (1.04 * q.^(143/108)).^(9/2)).^(-2/9);
end

function k = designKgam(N)
% The load sharing factor of the design's table (gbd.arch.stage.loadSharing) at N planets,
% NaN for a planet count it does not hold.
[counts, K] = gbd.arch.stage.loadSharing();
k = K(counts == N);
if isempty(k)
    k = NaN;
end
end

function T = Ts_planet(p)
% The torque on a planet in one mesh [N·m], as planet_stage takes it: T_s/N z_p/z_s.
T = p.Ts_Nm / p.Np * p.zp / p.zs;
end

function [t, y] = tenth(x, way)
% A tip diameter of an advice, {tr, en}: rounded to a tenth of a millimetre to the safe side,
% y the number shown. Three digits would take a large ring too far from its teeth.
z = 10 * x;
if strcmp(way, 'up')
    y = ceil(z - 1e-9) / 10;
else
    y = floor(z + 1e-9) / 10;
end
t = {gbd.ui.fmt(y, 'tr'), gbd.ui.fmt(y, 'en')};
end

function t = short(varargin)
% A computed value of a sentence, {tr, en} (gbd.calc.shared.short).
t = gbd.calc.shared.short(varargin{:});
end

function w = widthWarning(code, msg, grown, b, most, label, makeLighter)
% The warning code on a value the face width b [mm] raises, its message msg and
% grown(kb, km) the value over its limit at kb times the width and km times the module: the
% least width that meets the limit; where no width up to most, the largest the page takes,
% does, the module, or a lighter planet (makeLighter) where a larger module makes it worse.
[width, shown] = gbd.calc.shared.advised(b * leastWidth(@(k) grown(k, 1), most / b), 'up');
if shown <= most
    w = gbd.calc.warn(code, 'b_mm', 'warning', msg, say([code '_action'], label.b_mm, width));
elseif grown(1, 1.01) > grown(1, 1)
    w = gbd.calc.warn(code, 'm_mm', 'warning', msg, say('planetary_module_action', label.m_mm, most));
else
    w = gbd.calc.warn(code, 'mplanet_kg', 'warning', msg, makeLighter);
end
end

function k = leastWidth(grown, hi)
% The least factor k of the face width, 1 to hi, at which grown(k) reaches 1; Inf for none.
grid = exp(linspace(0, log(max(hi, 1)), 200));
at = find(arrayfun(grown, grid) >= 1, 1);
if isempty(at)
    k = Inf;
    return
end
lo = grid(max(at - 1, 1));
k = grid(at);
for step = 1:40
    mid = (lo + k) / 2;
    if grown(mid) >= 1
        k = mid;
    else
        lo = mid;
    end
end
end

function t = valueName(id, key, sunFirst)
% The name {tr, en} of the safety factor id (S_F1_sp_st), key the start of its dictionary
% row: planetary_r_ its name in the results table, planetary_near_ its name in a sentence.
part = regexp(id, '^(S_[HF])([12]?)_(sp|pr)(_st)?$', 'tokens', 'once');
args = {say(['planetary_mesh_' part{3}])};
if ~isempty(part{2})
    gears = gearNames(sunFirst, 'planetary_gear_');
    if strcmp(key, 'planetary_near_')
        gears = gearNames(sunFirst, 'planetary_of_');
    end
    args = [gears(1 + strcmp(part{3}, 'pr'), str2double(part{2})), args];
end
t = say([key part{1} part{4}], args{:});
end

function t = summaryOf(H, checks, sunFirst)
% The summary {tr, en} of a stage whose strength margin is known: whether it carries the
% load, the value nearest to its limit with that limit, and the other main values, with three
% significant digits. H are the checks of the margin; sunFirst as in gearNames.
of = @(id) H(strcmp({H.id}, id));
num = @(id) short(of(id).value, of(id).limit);
[~, k] = min([H.value] ./ [H.limit]);
c = H(k);
switch c.id
    case 'S_H_sp'
        rest = say('planetary_summary_rest_S_H_sp', num('S_H_pr'), num('L10_mis'));
    case 'S_H_pr'
        rest = say('planetary_summary_rest_S_H_pr', num('S_H_sp'), num('L10_mis'));
    case 'L10_mis'
        rest = say('planetary_summary_rest_L10_mis', num('S_H_sp'), num('S_H_pr'));
    otherwise
        rest = say('planetary_summary_rest_other', num('S_H_sp'), num('S_H_pr'), num('L10_mis'));
end
key = 'planetary_summary_good';
form = 'planetary_summary_near';
if any(strcmp({H.state}, 'finding'))
    key = 'planetary_summary_bad';
    form = 'planetary_summary_below';
elseif any(strcmp({checks.state}, 'finding'))
    key = 'planetary_summary_other';
    form = 'planetary_summary_near_strength';
end
if strcmp(c.id, 'L10_mis')
    near = say([form '_L10_mis'], num(c.id), c.limit);
else
    near = say(form, valueName(c.id, 'planetary_near_', sunFirst), num(c.id), c.limit);
end
t = say(key, near, rest);
end

function r = realOrNaN(r)
% The struct r with every value that is not a real number set to NaN.
for name = reshape(fieldnames(r), 1, [])
    x = r.(name{1});
    if isnumeric(x) && ~isreal(x)
        r.(name{1}) = NaN;
    end
end
end
