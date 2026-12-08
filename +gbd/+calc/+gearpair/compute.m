function out = compute(in)
%COMPUTE The gear pair calculator: geometry with profile shift, ISO 6336 rating,
%   backlash, undercut and interference.
%   out = gbd.calc.gearpair.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.gearpair.spec.
%
%   Geometry: gbd.calc.gearpair.geometry, always; its rows and the checks of undercut,
%   start of contact, root form, the ring's tip circle and the contact ratio come from
%   it. Rating: on the design's path (root method 'design', no shift, no working centre
%   distance or tip diameters, an addendum of one module) legacy
%   iso6336_lite(gear_geometry(...)), the design's own rating; on every other pair
%   gbd.calc.gearpair.rate(geometry(...)). The static check rates again at Kst·T1 with
%   the static life factors (ZNTst, YNTst; gear 2's own as ZNT2, YNT2, as the design
%   does for its ring). ISO 6336-1:2019, Clause 1 leaves out pairs with a contact ratio
%   below 1 and pairs whose tip meets the mate's root fillet (g_f < 0 or dNf < dFf):
%   their six strength checks are not evaluated and say so, the rating rows stay for
%   information. The design's root method leaves the profile shift out: with a shift its
%   four bending checks are not evaluated and their rows hold NaN.
%
%   Checks: S_H, S_F1, S_F2, S_H_st, S_F1_st, S_F2_st (at least SHmin, SFmin); v (at
%   most vmax_ms); eps_alpha (at least 1); undercut1 (x1 at least x_min1), mesh_start1
%   (g_f1 at least 0), root_form1 (dNf1 at least dFf1), and in an external pair the same
%   for gear 2; tip_base2 in an internal pair (da2 at least db2); backlash (jn at least
%   jmin_mm) when jmin_mm is given. Backlash rows jt, jn when both thickness deviations
%   are given (ISO 21771-1:2024, (124), (126); ISO 21771-2:2025, 13.3: in an internal
%   pair a larger centre distance lowers the backlash).
%   The headline is the strength margin, the smallest of the six ratios S/S_min (NaN
%   while one of them is not evaluated). Every warning sits on the field to change and
%   says which way, its numbers rounded the safe way (gbd.ui.fmt 'Round').
%   Every text comes from data/strings/gearpair.csv.

S = gbd.calc.gearpair.spec();
[warnings, bad] = gbd.calc.shared.checkInputs(in, S);
label = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
end

GEO = {'pair_type', 'z1', 'z2', 'mn_mm', 'alphan_deg', 'beta_deg', 'b_mm', 'x1', 'x2', ...
    'aw_mm', 'da1_mm', 'da2_mm', 'haP', 'hfP', 'rhofP'};
LOAD = {'T1_Nm', 'KA', 'Kv', 'KHb', 'KHa', 'Kgam', 'Kst', 'ZE', 'sHlim1_MPa', 'sHlim2_MPa', ...
    'sFlim1_MPa', 'sFlim2_MPa', 'YM1', 'YM2', 'ZNT1', 'ZNT2', 'YNT1', 'YNT2', 'ZNTst1', ...
    'ZNTst2', 'YNTst1', 'YNTst2', 'ZLvR', 'fZCa', 'SHmin', 'SFmin', 'root_method'};
SPEED = {'z1', 'mn_mm', 'beta_deg', 'n1_rpm', 'vmax_ms'};
BACK = {'Asn1_mm', 'Asn2_mm', 'Aa_mm'};
whyGeo = inputReason(bad, GEO, label);
whyRate = inputReason(bad, [GEO, LOAD], label);
whySpeed = inputReason(bad, SPEED, label);
whyBack = inputReason(bad, [GEO, BACK], label);
whyLimit = inputReason(bad, [GEO, BACK, {'jmin_mm'}], label);

% ---------------------------------------------------------------- geometry
G = [];
internal = isequal(in.pair_type, 'internal') || isequal(in.pair_type, "internal");
if isempty(whyGeo)
    if internal && in.z2 <= in.z1
        warnings(end + 1) = warnOf('gearpair_internal_teeth', 'z2', 'error', {}, ...
            {label.z2, in.z1 + 1});
        whyGeo = say('gearpair_reason_geometry');
    else
        p = struct('z1', in.z1, 'z2', in.z2, 'mn', in.mn_mm, 'alpha_n', in.alphan_deg, ...
            'beta', in.beta_deg, 'b', in.b_mm, 'x1', in.x1, 'x2', in.x2, 'internal', internal, ...
            'haP', in.haP, 'hfP', in.hfP, 'rhofP', in.rhofP, 'aw', in.aw_mm, 'da1', in.da1_mm, ...
            'da2', in.da2_mm);
        G = gbd.calc.gearpair.geometry(p);
        if ~isfinite(G.alpha_wt)
            if ~isempty(in.aw_mm)
                limit = rounded(G.a * cos(G.alpha_t), 'up');
                warnings(end + 1) = warnOf('gearpair_aw_infeasible', 'aw_mm', 'error', {}, ...
                    {label.aw_mm, limit});
            else
                zsum = in.z2 + (1 - 2 * internal) * in.z1;
                inv_t = tan(G.alpha_t) - G.alpha_t;
                limit = rounded(-zsum * inv_t / (2 * tand(in.alphan_deg)), 'up');
                warnings(end + 1) = warnOf('gearpair_xsum_infeasible', 'x1', 'error', {}, ...
                    {label.x1, limit});
            end
            whyGeo = say('gearpair_reason_geometry');
        end
    end
end
if ~isempty(whyGeo) && isempty(whyRate)
    whyRate = whyGeo;
end
built = isempty(whyGeo);

rows = gbd.calc.row();
if ~isempty(G)
    rows = geometryRows(G, internal);
end

% conditions outside ISO 6336 (ISO 6336-1:2019, Clause 1): a contact ratio below 1, a
% tip that meets the mate's root below its involute (interference)
clash = [false, false];
if built
    clash(1) = G.g_f1 < 0 || G.dNf1 < G.dFf1;
    if ~internal
        clash(2) = G.g_f2 < 0 || G.dNf2 < G.dFf2;
    end
end
interference = any(clash);
epsLow = built && G.eps_alpha < 1;
ratable = isempty(whyRate);
whyStrength = whyRate;
if isempty(whyStrength) && (interference || epsLow)
    whyStrength = say('gearpair_reason_scope');
end

% ---------------------------------------------------------------- rating
r = [];
rs = [];
if isempty(whyRate)
    n1 = NaN;
    if ~any(strcmp(bad, 'n1_rpm'))
        n1 = in.n1_rpm;
    end
    f = struct('KA', in.KA, 'Kv', in.Kv, 'KHb', in.KHb, 'KHa', in.KHa, 'Kgam', in.Kgam, ...
        'ZNT', in.ZNT1, 'YNT', in.YNT1, 'ZNT2', in.ZNT2, 'YNT2', in.YNT2, 'fZCa', in.fZCa, ...
        'ZLvR', in.ZLvR, 'ZE', in.ZE, 'sHlim1', in.sHlim1_MPa, 'sFlim1', in.sFlim1_MPa, ...
        'sHlim2', in.sHlim2_MPa, 'sFlim2', in.sFlim2_MPa, 'YM1', in.YM1, 'YM2', in.YM2);
    fs = f;
    fs.ZNT = in.ZNTst1;
    fs.YNT = in.YNTst1;
    fs.ZNT2 = in.ZNTst2;
    fs.YNT2 = in.YNTst2;
    legacy = strcmp(in.root_method, 'design') && in.x1 == 0 && in.x2 == 0 ...
        && isempty(in.aw_mm) && isempty(in.da1_mm) && isempty(in.da2_mm) && in.haP == 1;
    if legacy
        g = gear_geometry(in.z1, in.z2, in.mn_mm, in.beta_deg, in.b_mm, internal, in.alphan_deg);
        r = iso6336_lite(g, in.T1_Nm, n1, f);
        rs = iso6336_lite(g, in.Kst * in.T1_Nm, n1, fs);
    else
        r = gbd.calc.gearpair.rate(G, in.T1_Nm, n1, f, in.root_method);
        rs = gbd.calc.gearpair.rate(G, in.Kst * in.T1_Nm, n1, fs, in.root_method);
    end
    r = realOrNaN(r);
    rs = realOrNaN(rs);
    rows = [rows, forceRows(r)];
end

% the pitch line velocity of the pinion's reference circle
d1 = NaN;
v = NaN;
if isempty(whySpeed)
    if ~isempty(G)
        d1 = G.d1;
    else
        d1 = in.z1 * (in.mn_mm / cos(deg2rad(in.beta_deg)));
    end
    v = pi * d1 * in.n1_rpm / 60000;
    rows(end + 1) = row('v', 'v', v, 'm/s', 'v', 'ISO 6336-1:2019, (4)');
end

% the design's root method with a shift: its tooth form factor does not hold
shift = '';
if isempty(whyRate) && strcmp(in.root_method, 'design')
    if in.x1 ~= 0
        shift = 'x1';
    elseif in.x2 ~= 0
        shift = 'x2';
    end
end
whyF = whyStrength;
if isempty(whyF) && ~isempty(shift)
    whyF = say('gearpair_reason_shift');
end
if ratable
    if ~isempty(shift)
        for name = {'Y_FS1', 'Y_FS2', 'sigma_F1', 'sigma_F2', 'S_F1', 'S_F2'}
            r.(name{1}) = NaN;
            rs.(name{1}) = NaN;
        end
    end
    rows = [rows, ratingRows(r, rs)];
end

% ---------------------------------------------------------------- checks
values = struct('S_H', NaN, 'S_F1', NaN, 'S_F2', NaN, 'S_H_st', NaN, 'S_F1_st', NaN, 'S_F2_st', NaN);
if ratable && ~interference && ~epsLow
    values = struct('S_H', r.S_H, 'S_F1', r.S_F1, 'S_F2', r.S_F2, 'S_H_st', rs.S_H, ...
        'S_F1_st', rs.S_F1, 'S_F2_st', rs.S_F2);
end
SHmin = NaN;
SFmin = NaN;
if isempty(whyRate)
    SHmin = in.SHmin;
    SFmin = in.SFmin;
end
nanWhy = say('gearpair_reason_nan');
checks = [
    check('S_H', values.S_H, SHmin, '–', 'min', pick(whyStrength, nanWhy))
    check('S_F1', values.S_F1, SFmin, '–', 'min', pick(whyF, nanWhy))
    check('S_F2', values.S_F2, SFmin, '–', 'min', pick(whyF, nanWhy))
    check('S_H_st', values.S_H_st, SHmin, '–', 'min', pick(whyStrength, nanWhy))
    check('S_F1_st', values.S_F1_st, SFmin, '–', 'min', pick(whyF, nanWhy))
    check('S_F2_st', values.S_F2_st, SFmin, '–', 'min', pick(whyF, nanWhy))
    ].';
vmax = NaN;
if isempty(whySpeed)
    vmax = in.vmax_ms;
end
checks(end + 1) = check('v', v, vmax, 'm/s', 'max', whySpeed);
geo = struct('eps_alpha', NaN, 'x1', NaN, 'x_min1', NaN, 'x2', NaN, 'x_min2', NaN, ...
    'g_f1', NaN, 'g_f2', NaN, 'dNf1', NaN, 'dFf1', NaN, 'dNf2', NaN, 'dFf2', NaN, ...
    'da2', NaN, 'db2', NaN);
if ~isempty(G)
    for name = reshape(fieldnames(geo), 1, [])
        geo.(name{1}) = G.(name{1});
    end
end
checks(end + 1) = check('eps_alpha', geo.eps_alpha, 1, '–', 'min', whyGeo);
checks(end + 1) = check('undercut1', geo.x1, geo.x_min1, '–', 'min', whyGeo);
if ~internal
    checks(end + 1) = check('undercut2', geo.x2, geo.x_min2, '–', 'min', whyGeo);
end
checks(end + 1) = check('mesh_start1', geo.g_f1, 0, 'mm', 'min', whyGeo);
if ~internal
    checks(end + 1) = check('mesh_start2', geo.g_f2, 0, 'mm', 'min', whyGeo);
end
checks(end + 1) = check('root_form1', geo.dNf1, geo.dFf1, 'mm', 'min', ...
    formReason(whyGeo, geo.g_f1, geo.dFf1));
if ~internal
    checks(end + 1) = check('root_form2', geo.dNf2, geo.dFf2, 'mm', 'min', ...
        formReason(whyGeo, geo.g_f2, geo.dFf2));
else
    checks(end + 1) = check('tip_base2', geo.da2, geo.db2, 'mm', 'min', whyGeo);
end

% ---------------------------------------------------------------- backlash
given = [~isempty(in.Asn1_mm), ~isempty(in.Asn2_mm)];
whyJ = whyBack;
if isempty(whyJ) && ~built
    whyJ = whyGeo;
end
if isempty(whyJ) && ~all(given)
    whyJ = say('gearpair_reason_backlash');
    if any(given)
        empty = 'Asn2_mm';
        if given(2)
            empty = 'Asn1_mm';
        end
        warnings(end + 1) = warnOf('gearpair_backlash_inputs', empty, 'info', {}, {label.(empty)});
    end
end
jn = NaN;
if isempty(whyJ)
    s = 1 - 2 * internal;
    jt = -(in.Asn1_mm + in.Asn2_mm) / cos(G.beta) + s * 2 * in.Aa_mm * tan(G.alpha_wt);
    jn = jt * cos(G.alpha_wt) * cos(G.beta_b);
    rows(end + 1) = row('jt', 'j_t', jt, 'mm', 'jt', 'ISO 21771-2:2025, 13.3');
    rows(end + 1) = row('jn', 'j_n', jn, 'mm', 'jn', 'ISO 21771-1:2024, (124), (126)');
end
if ~isempty(in.jmin_mm)
    if any(strcmp(bad, 'jmin_mm'))
        checks(end + 1) = check('backlash', NaN, NaN, 'mm', 'min', whyLimit);
    else
        checks(end + 1) = check('backlash', jn, in.jmin_mm, 'mm', 'min', whyJ);
    end
end

% ---------------------------------------------------------------- warnings on the result
if built
    for k = 1:2 - internal
        x = in.(sprintf('x%d', k));
        x_min = G.(sprintf('x_min%d', k));
        if x < x_min
            field = sprintf('x%d', k);
            warnings(end + 1) = warnOf('gearpair_undercut', field, 'warning', ...
                {say(sprintf('gearpair_gear%d', k)), x, x_min}, ...
                {label.(field), rounded(x_min, 'up')}); %#ok<AGROW>
        end
    end
    if interference
        % the gear whose root the mate's tip meets: its shift up, or the mate's tip
        % shortened (an external tip smaller, the ring's tip larger)
        k = find(clash, 1);
        tip = {'gearpair_tip_gear', 'gearpair_tip_pinion'};
        if internal
            tip{1} = 'gearpair_tip_ring';
        end
        field = sprintf('x%d', k);
        warnings(end + 1) = warnOf('gearpair_interference', field, 'warning', ...
            {say(sprintf('gearpair_name%d', k))}, {label.(field), say(tip{k})});
    end
    if epsLow
        warnings(end + 1) = warnOf('gearpair_eps_low', 'x1', 'warning', {G.eps_alpha}, {label.x1});
    end
    if internal && G.da2 < G.db2
        warnings(end + 1) = warnOf('gearpair_tip_base', 'x2', 'warning', {}, ...
            {label.x2, rounded(G.db2, 'up')});
    end
end
if ~isempty(shift)
    warnings(end + 1) = warnOf('gearpair_root_design_shift', shift, 'warning', {}, {label.(shift)});
end
byId = @(id) checks(strcmp({checks.id}, id));
H = [byId('S_H'), byId('S_H_st')];
if any(strcmp({H.state}, 'finding'))
    SH = min([H.value]);
    warnings(end + 1) = warnOf('gearpair_strength_H', 'b_mm', 'warning', {SH, in.SHmin}, ...
        {label.b_mm, rounded(in.b_mm * (in.SHmin / SH)^2, 'up')});
end
F = [byId('S_F1'), byId('S_F2'), byId('S_F1_st'), byId('S_F2_st')];
if any(strcmp({F.state}, 'finding'))
    SF = min([F(~strcmp({F.state}, 'not_evaluated')).value]);
    warnings(end + 1) = warnOf('gearpair_strength_F', 'mn_mm', 'warning', {SF, in.SFmin}, ...
        {label.mn_mm, rounded(in.mn_mm * sqrt(in.SFmin / SF), 'up')});
end
if isfinite(v) && isfinite(vmax) && v > vmax
    warnings(end + 1) = warnOf('gearpair_speed', 'n1_rpm', 'warning', {v, vmax}, ...
        {label.n1_rpm, rounded(vmax * 60000 / (pi * d1), 'down')});
end

% ---------------------------------------------------------------- headline and summary
six = checks(1:6);
ratio = [six.value] ./ [six.limit];
margin = NaN;
if ~any(strcmp({six.state}, 'not_evaluated'))
    margin = min(ratio);
end
out.headline = gbd.calc.shared.headline(say('gearpair_headline'), margin, '–', checks);
if ~isnan(margin)
    t = say('gearpair_summary', margin, values.S_H, values.S_F1, values.S_F2);
else
    first = six(find(strcmp({six.state}, 'not_evaluated'), 1));
    t = say('gearpair_summary_none', {first.reason_tr, first.reason_en});
end
out.summary_tr = t{1};
out.summary_en = t{2};
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = {};
if any(isfinite(ratio))
    out.figures = {@(ax, lang) drawSafety(ax, lang, ratio)};
end
end

% ---------------------------------------------------------------- rows

function R = geometryRows(G, internal)
% The rows of the geometry G; the second gear's undercut, start of contact and root form
% in an external pair only.
src = 'ISO 21771-1:2024, ';
list = {
    'd1',        'd_1',              G.d1,                'mm', 'd',         '(1), (2)'
    'd2',        'd_2',              G.d2,                'mm', 'd',         '(1), (2)'
    'db1',       'd_{b1}',           G.db1,               'mm', 'db',        '(6)'
    'db2',       'd_{b2}',           G.db2,               'mm', 'db',        '(6)'
    'da1',       'd_{a1}',           G.da1,               'mm', 'da',        '(36)'
    'da2',       'd_{a2}',           G.da2,               'mm', 'da',        '(36)'
    'df1',       'd_{f1}',           G.df1,               'mm', 'df',        '(37)'
    'df2',       'd_{f2}',           G.df2,               'mm', 'df',        '(37)'
    'dw1',       'd_{w1}',           G.dw1,               'mm', 'dw',        '(67)'
    'dw2',       'd_{w2}',           G.dw2,               'mm', 'dw',        '(68)'
    'alpha_t',   '\alpha_t',         rad2deg(G.alpha_t),  '°',  'alpha_t',   '(8)'
    'alpha_wt',  '\alpha_{wt}',      rad2deg(G.alpha_wt), '°',  'alpha_wt',  '(65), (66)'
    'a',         'a',                G.a,                 'mm', 'a',         '(76)'
    'aw',        'a_w',              G.aw,                'mm', 'aw',        '(65)'
    'y',         'y',                G.y,                 '–',  'y',         '(76)'
    'xsum_aw',   'x_2 \pm x_1',      G.xsum_aw,           '–',  'xsum',      '(77)'
    'eps_alpha', '\epsilon_\alpha',  G.eps_alpha,         '–',  'eps_alpha', '(94), (113)'
    'eps_beta',  '\epsilon_\beta',   G.eps_beta,          '–',  'eps_beta',  '(116)'
    'eps_gamma', '\epsilon_\gamma',  G.eps_gamma,         '–',  'eps_gamma', '(120)'
    'x_min1',    'x_{1,min}',        G.x_min1,            '–',  'x_min',     '(263)'
    'x_min2',    'x_{2,min}',        G.x_min2,            '–',  'x_min',     '(263)'
    'g_f1',      'g_{f1}',           G.g_f1,              'mm', 'g_f1',      '(101), (104)'
    'dNf1',      'd_{Nf1}',          G.dNf1,              'mm', 'dNf',       '(79)'
    'dFf1',      'd_{Ff1}',          G.dFf1,              'mm', 'dFf',       '(256)'
    'g_f2',      'g_{f2}',           G.g_f2,              'mm', 'g_f2',      '(101), (104)'
    'dNf2',      'd_{Nf2}',          G.dNf2,              'mm', 'dNf',       '(86)'
    'dFf2',      'd_{Ff2}',          G.dFf2,              'mm', 'dFf',       '(256)'
    };
if internal
    list = list(~ismember(list(:, 1), {'x_min2', 'g_f2', 'dNf2', 'dFf2'}), :);
end
R = gbd.calc.row();
for k = 1:size(list, 1)
    R(end + 1) = row(list{k, 1}, list{k, 2}, list{k, 3}, list{k, 4}, list{k, 5}, ...
        [src list{k, 6}]); %#ok<AGROW>
end
end

function R = forceRows(r)
% The forces of the rating r.
R = [row('Ft', 'F_t', r.Ft, 'N', 'Ft', 'ISO 6336-1:2019, (1)')
    row('Fr', 'F_r', r.Fr, 'N', 'Fr', 'ISO 6336-1:2019, (1); ISO 21771-1:2024, (67)')
    row('Fa', 'F_a', r.Fa, 'N', 'Fa', 'ISO 6336-1:2019, (1); ISO 21771-1:2024, (71)')].';
end

function R = ratingRows(r, rs)
% The factors, stresses and safeties of the rating r and of the static rating rs.
% The design's root model: DIN 3990-3 method C type, from the turboprop-from-turboshaft
% final report, IV.C, pp. 16-17. A row has one source for both languages, so the
% citation is kept free of words (the sources panel says it in full).
design = 'DIN 3990-3, C (YFS·Yε); turboprop-from-turboshaft, IV.C, 16–17';
list = {
    'Z_H',      'Z_H',               r.Z_H,       '–',   'Z_H',      'ISO 6336-2:2019, (16)'
    'Z_eps',    'Z_\epsilon',        r.Z_eps,     '–',   'Z_eps',    'ISO 6336-2:2019, (29)–(31)'
    'Z_beta',   'Z_\beta',           r.Z_beta,    '–',   'Z_beta',   'ISO 6336-2:2019, (41)'
    'Z_B',      'Z_B',               r.Z_B,       '–',   'Z_BD',     'ISO 6336-2:2019, (17)–(23)'
    'Z_D',      'Z_D',               r.Z_D,       '–',   'Z_BD',     'ISO 6336-2:2019, (17)–(23)'
    'sigma_H',  '\sigma_H',          r.sigma_H,   'MPa', 'sigma_H',  'ISO 6336-2:2019, (3)–(5)'
    'S_H1',     'S_{H1}',            r.S_H1,      '–',   'S_Hk',     'ISO 6336-2:2019, (1), (6)'
    'S_H2',     'S_{H2}',            r.S_H2,      '–',   'S_Hk',     'ISO 6336-2:2019, (2), (6)'
    'S_H',      'S_H',               r.S_H,       '–',   'S_H',      'ISO 6336-2:2019, (1), (2)'
    'K_Fbeta',  'K_{F\beta}',        r.K_Fbeta,   '–',   'K_Fbeta',  'ISO 6336-1:2019, (71), (72)'
    'Y_eps',    'Y_\epsilon',        r.Y_eps,     '–',   'Y_eps',    'ISO 6336-1:2019, (76)'
    'Y_beta',   'Y_\beta',           r.Y_beta,    '–',   'Y_beta',   'ISO 6336-3:2019, (66), (67)'
    'Y_FS1',    'Y_{FS1}',           r.Y_FS1,     '–',   'Y_FS',     design
    'Y_FS2',    'Y_{FS2}',           r.Y_FS2,     '–',   'Y_FS',     design
    'sigma_F1', '\sigma_{F1}',       r.sigma_F1,  'MPa', 'sigma_F',  design
    'sigma_F2', '\sigma_{F2}',       r.sigma_F2,  'MPa', 'sigma_F',  design
    'S_F1',     'S_{F1}',            r.S_F1,      '–',   'S_F',      'ISO 6336-3:2019, (1), (5)'
    'S_F2',     'S_{F2}',            r.S_F2,      '–',   'S_F',      'ISO 6336-3:2019, (2), (5)'
    'S_H_st',   'S_{H,st}',          rs.S_H,      '–',   'S_H_st',   'ISO 6336-2:2019, (1), (2)'
    'S_F1_st',  'S_{F1,st}',         rs.S_F1,     '–',   'S_F_st',   'ISO 6336-3:2019, (1), (5)'
    'S_F2_st',  'S_{F2,st}',         rs.S_F2,     '–',   'S_F_st',   'ISO 6336-3:2019, (2), (5)'
    };
R = gbd.calc.row();
for k = 1:size(list, 1)
    R(end + 1) = row(list{k, :}); %#ok<AGROW>
end
end

function r = row(id, symbol, value, unit, method, source)
% A row of id: its label gearpair_r_<id> and method gearpair_m_<method> from the
% dictionary.
r = gbd.calc.row(id, say(['gearpair_r_' id]), symbol, value, unit, ...
    say(['gearpair_m_' method]), source);
end

% ---------------------------------------------------------------- checks and warnings

function c = check(id, value, limit, unit, sense, why)
% The check id of value against limit; why ({tr, en}) when it cannot be evaluated.
c = gbd.calc.shared.limitCheck(id, say(['gearpair_chk_' id]), value, limit, unit, sense, why);
end

function w = warnOf(code, field, severity, msgArgs, actionArgs)
% The warning code on field: its message gearpair_<code>_msg and action
% gearpair_<code>_action, each with its arguments (gbd.calc.shared.say).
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
why = say('gearpair_reason_inputs', {strjoin(tr, ', '), strjoin(en, ', ')});
end

function why = formReason(whyGeo, g_f, dFf)
% Why the root form check of a gear is not evaluated: the geometry, a contact that
% starts before the base tangent point (no start of active profile) or an undercut
% tooth (no root form diameter by the rack relation).
why = whyGeo;
if ~isempty(why)
    return
end
if ~(g_f >= 0)
    why = say('gearpair_reason_nostart');
elseif isnan(dFf)
    why = say('gearpair_reason_noform');
else
    why = say('gearpair_reason_nan');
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

function t = rounded(x, direction)
% x in the number format of each language, rounded the safe way, {tr, en}.
t = {gbd.ui.fmt(x, 'tr', 'Round', direction), gbd.ui.fmt(x, 'en', 'Round', direction)};
end

function r = realOrNaN(r)
% The rating r with every value that is not a real number set to NaN.
for name = reshape(fieldnames(r), 1, [])
    x = r.(name{1});
    if ~isreal(x)
        r.(name{1}) = NaN;
    end
end
end
