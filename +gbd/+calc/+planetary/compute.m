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
%   c_min·m and g_post,min, undercut (z at least ⌊2/sin²α_n⌋, 17 at 20°) and the ring's
%   tip circle outside its base circle (d_a,r = m(z_r − 2) ≥ d_b,r = m z_r cos α_n, the
%   involute starts at the base circle; z_r ≥ 34 at 20°). The Willis
%   speeds follow: n_c = n_s/i, i = 1 + z_r/z_s, n_p,rel = (n_s − n_c) z_s/z_p,
%   n_p = n_c − n_p,rel. The two meshes and the planet bearing are the design's own:
%   legacy planet_stage with gbd.calc.planetary.legacyInputs of the inputs (both meshes
%   rated by iso6336_lite, rated and static, K_gamma on the load, the planet bearing by
%   planet_bearing); a planet mass given (mplanet_kg) sizes the bearing again with it.
%   The legacy bearing model fixes the load rating factor f_c at 88; here f_c follows the
%   roller diameter ratio γ = D_w/D_pw by ISO/TR 1281-1:2021, (34), with λν = 0.83 of its
%   Table 2 (the relation ISO 281:2007, Table 7 is built from), so C scales by f_c/88 and
%   both lives by (f_c/88)^(10/3). On a design's own set (gbd.calc.planetary.designSets:
%   the load sharing factor given at the design's table value and the planet mass from
%   the geometry) an info warning on brgDw gives the two ratios against the design's trace.
%   A stage that is not coaxial, or whose load sharing factor is empty at a planet count
%   the design's table does not hold, is not rated: its strength and bearing checks are
%   not evaluated and say why; a bearing that does not fit inside the planet (outer race
%   diameter zero or below) is not evaluated either, nor is the planet-ring mesh when
%   the ring's tip circle lies inside its base circle. No row carries a complex value.
%
%   Checks: assembly, coaxial, neighbour, post_gap, undercut_s, undercut_p, ring_tip;
%   S_H, S_F1, S_F2 of the sun-planet (_sp) and planet-ring (_pr) meshes and of their
%   static checks (_st) against SHmin and SFmin; v_sp (at most vmax_ms); L10_mis (at least L10req_h)
%   and s0 (at least s0min) of the planet bearing. Gear 1 of the sun-planet mesh is the
%   smaller of sun and planet, gear 1 of the planet-ring mesh the planet. A check whose
%   inputs are not valid is not evaluated and names them. The headline is the strength
%   margin, the smallest of the twelve ratios S/S_min and L_10,mis/L_10,req (NaN while
%   one of them is not evaluated). Every finding has a warning on the field to change
%   that says which way; the bearing life advice follows the load that governs it.
%   Every text comes from data/strings/planetary.csv.

S = gbd.calc.planetary.spec();
[warnings, bad] = gbd.calc.shared.checkInputs(in, S);
label = struct();
range = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
    range.(d.id) = [d.lo, d.hi];
end

% tooth and planet counts are whole numbers
for id = {'zs', 'zp', 'zr', 'Np'}
    if any(strcmp(bad, id{1})) || in.(id{1}) == round(in.(id{1}))
        continue
    end
    warnings(end + 1) = warnOf('planetary_integer', id{1}, 'warning', {label.(id{1})}, ...
        {label.(id{1}), range.(id{1})(1), range.(id{1})(2)}); %#ok<AGROW>
    bad{end + 1} = id{1}; %#ok<AGROW>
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
L = gbd.calc.planetary.legacyInputs(p);

TEETH = {'zs', 'zp', 'zr', 'Np'};
GEO = [TEETH, {'m_mm'}];
RATE = [GEO, {'b_mm', 'alphan_deg', 'Ts_Nm', 'Kgam', 'KA', 'Kv', 'KHb', 'KHa', 'ZE', ...
    'sHlim_MPa', 'sFlim_MPa', 'sHlimR_MPa', 'sFlimR_MPa', 'YMp', 'ZLvR', 'fZCa'}];
LIFE = {'ZNT', 'YNT', 'Kst', 'ZNTst', 'YNTst', 'ZNTstR', 'YNTstR'};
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
% the ring is cut with a full addendum: its tip circle has to lie outside its base
% circle, where the involute starts (z_r − 2 > z_r cos α_n)
dar = m * (zr - 2);
dbr = m * zr * cosd(p.alphan_deg);
zrmin = floor(2 / (1 - cosd(p.alphan_deg))) + 1;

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
    warnings(end + 1) = warnOf('planetary_bearing_fit', 'zp', 'warning', {Dor}, ...
        {label.zp, floor(2.5 + 2 * p.rim) + 1});
    fitWhy = say('planetary_reason_fit');
end
% the planet-ring mesh has an involute only with the ring's tip outside its base circle
ringWhy = {};
if isempty(why({'zr', 'm_mm', 'alphan_deg'})) && dar < dbr
    ringWhy = say('planetary_reason_ring_tip');
end
gate = @(w) pick(w, stageWhy);
gateRing = @(w) pick(gate(w), ringWhy);
gateBrg = @(w) pick(pick(w, stageWhy), fitWhy);

% ---------------------------------------------------------------- the design's stage
nanRating = struct('S_H', NaN, 'S_F1', NaN, 'S_F2', NaN);
R = {nanRating, nanRating; nanRating, nanRating};
brg = struct('L10_mission', NaN, 's0', NaN);
s = [];
if isempty(why(GEO)) && coaxial && ~isnan(L.Kgam)
    s = planet_stage(zs, zp, zr, N, m, p.b_mm, p.Ts_Nm, p.ns_rpm, L);
    R = {realOrNaN(s.r_sp), realOrNaN(s.rs_sp); realOrNaN(s.r_pr), realOrNaN(s.rs_pr)};
    brg = s.brg;
    mp = s.m_planet;
    if ~isempty(p.mplanet_kg)
        Ftb = 2000 * p.Ts_Nm / N * L.Kgam / ds;
        brg = planet_bearing(dp, m, p.b_mm, Ftb, p.mplanet_kg, (ds + dp) / 2, s.n_c, s.n_p_rel, L);
        mp = p.mplanet_kg;
    end
    % f_c at the bearing's own γ in place of the legacy model's flat 88: C ∝ f_c and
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
    rows = [rows, row('asm_q', '(z_s + z_r)/N', q, '–', 'asm_q', ...
        [dudley '(22.1), 1076; Lynwander, Gear Drive Systems, 312–313']), ...
        row('coax_d', 'z_r - z_s - 2 z_p', coax, '–', 'coax_d', [dudley '(22.2), 1076'])];
end
if isempty(why(GEO))
    iso = 'ISO 21771-1:2024, ';
    rows = [rows, row('a', 'a', a, 'mm', 'a', [iso '(69), x = 0']), ...
        row('d_s', 'd_s', ds, 'mm', 'd', [iso '(1)']), row('d_p', 'd_p', dp, 'mm', 'd', [iso '(1)']), ...
        row('d_r', 'd_r', zr * m, 'mm', 'd', [iso '(1)']), ...
        row('d_ap', 'd_{ap}', dap, 'mm', 'd_ap', [iso '(36); ISO 53:1998']), ...
        row('gap', 'g', gap, 'mm', 'gap', [dudley '(22.4), 1077']), ...
        row('d_ar', 'd_{ar}', dar, 'mm', 'd_ar', [iso '(36); ISO 53:1998'])];
    if isempty(why({'alphan_deg'}))
        rows(end + 1) = row('d_br', 'd_{br}', dbr, 'mm', 'd_br', [iso '4.4.2, (6)']);
    end
end
if isempty(why({'Np', 'Kgam'})) && ~isnan(L.Kgam)
    if isempty(p.Kgam)
        rows(end + 1) = row('Kgam_used', 'K_\gamma', L.Kgam, '–', 'Kgam_table', ...
            'turboprop-from-turboshaft, Kγ (N = 3, 4, 5)');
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
end
if ~isempty(s) && isempty(gateBrg(why([BRG, {'Kst', 'kos'}])))
    rows = [rows, bearingRows(brg, mp)];
end

% ---------------------------------------------------------------- checks
checks = gbd.calc.check();
whyA = why({'zs', 'zr', 'Np'});
if isempty(whyA)
    checks(end + 1) = rule('assembly', abs(q - round(q)) < 1e-9, q, NaN, say('planetary_reason_assembly', q));
else
    checks(end + 1) = rule('assembly', [], NaN, NaN, whyA);
end
whyC = why({'zs', 'zp', 'zr'});
if isempty(whyC)
    checks(end + 1) = rule('coaxial', coaxial, coax, 0, say('planetary_reason_coaxial_rule', coax));
else
    checks(end + 1) = rule('coaxial', [], NaN, 0, whyC);
end
checks(end + 1) = limit('neighbour', say('planetary_chk_neighbour'), gap, p.cmin * m, 'mm', 'min', ...
    why({'zs', 'zp', 'Np', 'm_mm', 'cmin'}));
checks(end + 1) = limit('post_gap', say('planetary_chk_post_gap'), gap, p.gpostmin_mm, 'mm', 'min', ...
    why({'zs', 'zp', 'Np', 'm_mm', 'gpostmin_mm'}));
checks(end + 1) = limit('undercut_s', say('planetary_chk_undercut_s'), zs, zlim, '–', 'min', ...
    why({'zs', 'alphan_deg'}));
checks(end + 1) = limit('undercut_p', say('planetary_chk_undercut_p'), zp, zlim, '–', 'min', ...
    why({'zp', 'alphan_deg'}));
checks(end + 1) = limit('ring_tip', say('planetary_chk_ring_tip'), dar, dbr, 'mm', 'min', ...
    why({'zr', 'm_mm', 'alphan_deg'}));
tags = {'sp', 'pr'};
gates = {gate, gateRing};
for j = 1:2
    t = tags{j};
    whyH = gates{j}(why([RATE, {'ZNT', 'SHmin'}]));
    whyF = gates{j}(why([RATE, {'YNT', 'SFmin'}]));
    whyHst = gates{j}(why([RATE, {'Kst', 'ZNTst', 'ZNTstR', 'SHmin'}]));
    whyFst = gates{j}(why([RATE, {'Kst', 'YNTst', 'YNTstR', 'SFmin'}]));
    mesh = say(['planetary_mesh_' t]);
    [r, rs] = R{j, :};
    checks = [checks, ...
        limit(['S_H_' t], say('planetary_r_S_H', mesh), r.S_H, p.SHmin, '–', 'min', whyH), ...
        limit(['S_F1_' t], say('planetary_r_S_F', names{j, 1}, mesh), r.S_F1, p.SFmin, '–', 'min', whyF), ...
        limit(['S_F2_' t], say('planetary_r_S_F', names{j, 2}, mesh), r.S_F2, p.SFmin, '–', 'min', whyF), ...
        limit(['S_H_' t '_st'], say('planetary_r_S_H_st', mesh), rs.S_H, p.SHmin, '–', 'min', whyHst), ...
        limit(['S_F1_' t '_st'], say('planetary_r_S_F_st', names{j, 1}, mesh), rs.S_F1, p.SFmin, ...
            '–', 'min', whyFst), ...
        limit(['S_F2_' t '_st'], say('planetary_r_S_F_st', names{j, 2}, mesh), rs.S_F2, p.SFmin, ...
            '–', 'min', whyFst)]; %#ok<AGROW>
end
checks(end + 1) = limit('v_sp', say('planetary_chk_v_sp'), vsp, p.vmax_ms, 'm/s', 'max', ...
    why({'zs', 'zr', 'm_mm', 'ns_rpm', 'vmax_ms'}));
checks(end + 1) = limit('L10_mis', say('planetary_chk_L10_mis'), brg.L10_mission, p.L10req_h, 'h', ...
    'min', gateBrg(why([BRG, {'L10req_h'}])));
checks(end + 1) = limit('s0', say('planetary_chk_s0'), brg.s0, p.s0min, '–', 'min', ...
    gateBrg(why([BRG, {'Kst', 'kos', 's0min'}])));
state = @(id) checks(strcmp({checks.id}, id)).state;

% ---------------------------------------------------------------- warnings on the result
% fixing coaxiality changes the teeth, so the assembly advice waits for it to pass; a
% coaxial stage has z_s + z_r = 2 (z_s + z_p), so two planets always assemble. While
% coaxiality is a finding or not evaluated, the assembly finding gives its reason only.
if strcmp(state('assembly'), 'finding') && strcmp(state('coaxial'), 'pass')
    total = zs + zr;
    n = range.Np(1):range.Np(2);
    warnings(end + 1) = gbd.calc.warn('planetary_assembly', 'Np', 'warning', ...
        say('planetary_assembly_msg', q), ...
        say('planetary_assembly_action', label.Np, listOf(n(mod(total, n) == 0)), total));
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
G = checks(ismember({checks.id}, {'neighbour', 'post_gap'}));
if any(strcmp({G.state}, 'finding'))
    need = max([G(~strcmp({G.state}, 'not_evaluated')).limit]);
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
    warnings(end + 1) = gbd.calc.warn('planetary_neighbour', 'Np', 'warning', ...
        say('planetary_neighbour_msg', gap, need), action);
end
% like the assembly advice, the ring's advice waits for coaxiality
if strcmp(state('ring_tip'), 'finding') && ~strcmp(state('coaxial'), 'finding')
    warnings(end + 1) = warnOf('planetary_ring_tip', 'zr', 'warning', {dar, dbr}, ...
        {label.zr, zrmin, p.alphan_deg});
end
U = {'undercut_s', 'zs', zs, 'planetary_name_sun'; 'undercut_p', 'zp', zp, 'planetary_name_planet'};
for k = 1:2
    if strcmp(state(U{k, 1}), 'finding')
        warnings(end + 1) = warnOf('planetary_undercut', U{k, 2}, 'warning', ...
            {say(U{k, 4}), U{k, 3}, zlim}, {label.(U{k, 2}), zlim}); %#ok<AGROW>
    end
end
S12 = checks(ismember({checks.id}, strengthIds()) & strcmp({checks.state}, 'finding'));
if ~isempty(S12)
    [~, worst] = min([S12.value] ./ [S12.limit]);
    c = S12(worst);
    warnings(end + 1) = warnOf('planetary_strength', 'b_mm', 'warning', ...
        {{c.label_tr, c.label_en}, c.value, c.limit}, {label.b_mm, range.b_mm(2)});
end
if strcmp(state('v_sp'), 'finding')
    % the pitch line velocity is proportional to the module at given teeth and speed,
    % and to the sun's speed at a given module; the advice rounds down (to 0.01 mm, to
    % 1 rpm), so the value it names passes. Below the smallest module the page takes,
    % the advice turns to the speed.
    mv = floor(100 * m * p.vmax_ms / vsp) / 100;
    if mv >= range.m_mm(1)
        warnings(end + 1) = warnOf('planetary_v_sp', 'm_mm', 'warning', {vsp, p.vmax_ms}, ...
            {label.m_mm, mv});
    else
        warnings(end + 1) = gbd.calc.warn('planetary_v_sp', 'ns_rpm', 'warning', ...
            say('planetary_v_sp_msg', vsp, p.vmax_ms), ...
            say('planetary_v_sp_speed_action', label.ns_rpm, floor(p.ns_rpm * p.vmax_ms / vsp), ...
            label.m_mm, range.m_mm(1)));
    end
end
if strcmp(state('L10_mis'), 'finding')
    % d ln L/d ln b = (10/3)(7/9 − Σ w_j F_c²/P_j²) when the planet's mass grows with b
    % (C ∝ L_w^(7/9) ∝ b^(7/9), F_c ∝ m_p ∝ b), w_j the share of mission step j in the
    % damage; a given mass keeps F_c and a wider face then always helps
    P = hypot(brg.F_gear * L.mission(:, 2), brg.F_c);
    share = L.mission(:, 1) .* P.^(10/3);
    share = share / sum(share);
    slope = 10/3 * (7/9 - isempty(p.mplanet_kg) * sum(share .* brg.F_c^2 ./ P.^2));
    if slope > 0
        warnings(end + 1) = warnOf('planetary_bearing_life', 'b_mm', 'warning', ...
            {brg.L10_mission, p.L10req_h}, {label.b_mm, range.b_mm(2)});
    else
        warnings(end + 1) = warnOf('planetary_bearing_centrifugal', 'mplanet_kg', 'warning', ...
            {brg.L10_mission, p.L10req_h, brg.F_c, brg.F_gear}, {label.mplanet_kg, mp, label.ns_rpm});
    end
end
if strcmp(state('s0'), 'finding')
    % C0 ∝ L_w ∝ b; a centrifugal load that grows with b too never outgrows it
    warnings(end + 1) = warnOf('planetary_s0', 'b_mm', 'warning', {brg.s0, p.s0min}, ...
        {label.b_mm, range.b_mm(2)});
end
% the note on the design's flat f_c = 88 matters where the inputs are a design's own
% stage: designSets gives the load sharing factor of the design's table and leaves the
% planet mass to the geometry, as the design rates it
designSet = ~isempty(p.Kgam) && isempty(p.mplanet_kg) && isempty(why({'Np', 'Kgam'})) ...
    && p.Kgam == designKgam(N);
if any(strcmp({rows.id}, 'fc')) && designSet
    warnings(end + 1) = warnOf('planetary_fc_design', 'brgDw', 'info', ...
        {brg.gamma, brg.fc, brg.fc / 88, (brg.fc / 88)^(10/3)}, {});
end

% ---------------------------------------------------------------- headline and summary
H = checks(ismember({checks.id}, [strengthIds(), {'L10_mis'}]));
ratio = [H.value] ./ [H.limit];
margin = NaN;
if ~any(strcmp({H.state}, 'not_evaluated'))
    margin = min(ratio);
end
out.headline = gbd.calc.shared.headline(say('planetary_headline'), margin, '–', checks);
if ~isnan(margin)
    value = @(id) checks(strcmp({checks.id}, id)).value;
    t = say('planetary_summary', margin, value('S_H_sp'), value('S_H_pr'), value('L10_mis'));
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
design = 'DIN 3990-3, C (YFS·Yε); turboprop-from-turboshaft, IV.C, 16–17';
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
    'S_F1',      'S_{F1}',            r.S_F1,       '–',   'S_F',       {names{1}, M},   'ISO 6336-3:2019, (1), (5)'
    'S_F2',      'S_{F2}',            r.S_F2,       '–',   'S_F',       {names{2}, M},   'ISO 6336-3:2019, (2), (5)'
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

function R = bearingRows(b, mp)
% The rows of the planet bearing b (legacy planet_bearing) and the planet mass mp.
model = 'turboprop-from-turboshaft, IV.C, 16 (ISO/TR 1281-1)';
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

function names = gearNames(sunFirst)
% The gear names {tr, en} of the two meshes: row 1 the sun-planet mesh (gear 1 the
% smaller of sun and planet), row 2 the planet-ring mesh (the planet, then the ring).
sun = say('planetary_gear_sun');
planet = say('planetary_gear_planet');
names = {sun, planet; planet, say('planetary_gear_ring')};
if ~sunFirst
    names(1, :) = {planet, sun};
end
end

% ---------------------------------------------------------------- checks and warnings

function c = limit(id, lbl, value, lim, unit, sense, why)
% The check id of value against lim (gbd.calc.shared.limitCheck); not evaluated, with
% the reason why ({tr, en}), while why is given, and for a value that is not a number.
if ~isempty(why)
    value = NaN;
    lim = NaN;
end
c = gbd.calc.shared.limitCheck(id, lbl, value, lim, unit, sense, pick(why, say('planetary_reason_nan')));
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
% The load sharing factor of the design's table (legacy rgb_inputs) at N planets, NaN
% for a planet count it does not hold.
base = rgb_inputs();
k = base.Kgam(base.N_list == N);
if isempty(k)
    k = NaN;
end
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
