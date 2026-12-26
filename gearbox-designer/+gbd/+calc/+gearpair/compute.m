function out = compute(in)
%COMPUTE The gear pair calculator: geometry with profile shift, ISO 6336 rating,
%   backlash, undercut and interference.
%   out = gbd.calc.gearpair.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.gearpair.spec.
%
%   Geometry: gbd.calc.gearpair.geometry, always; its rows and the checks of undercut,
%   start of contact, root form, tip thickness, the ring's tip circle and the contact
%   ratio come from it. Rating: on the design's path (root method 'design', no shift, no
%   working centre distance or tip diameters, the standard rack depth of 1 + 1.25
%   modules, b at least three tooth depths) iso6336_lite(gear_geometry(...)), the
%   design's own rating; on every other pair gbd.calc.gearpair.rate(geometry(...)), with
%   the root method of root_method: 'iso_b' (the default) Method B of ISO 6336-3:2019
%   for every external gear with the basic rack of the inputs as the tool's, the ring of
%   an internal pair by the design's approach (an info note on root_method says so), or
%   'design'. The static check rates again at Kst·T1 with the static life factors (ZNTst,
%   YNTst; gear 2's own as ZNT2, YNT2, as the design does for its ring). The rated bending
%   safeties take the size factor Y_X of ISO 6336-3 for case-hardened steel
%   (gbd.calc.shared.sizeFactor: 1 up to mn = 5 mm, 1.05 - 0.01 mn above, 0.8 from 25 mm
%   on) on either path; the static ones its static value, 1.
%   ISO 6336-1:2019, Clause 1 leaves out pairs with a contact ratio below 1, pointed
%   teeth, tips that meet the mate's root fillet (g_f < 0 or dNf < dFf) and meshes
%   without backlash (j_bn of at most 1e-9 mm from the deviations, or, when the
%   deviations are not given, shifts too thick for a given a_w): their six strength
%   checks are not evaluated and say so, the rating rows stay for information. With
%   both deviations given and an input of the backlash invalid, whether the mesh has
%   backlash is not known: the six are not evaluated either and name that input. The
%   centre distance deviation Aa_mm is checked only with both deviations given, the
%   only case it acts in; an invalid one left unused gets the info note
%   gearpair_aa_unused on its field, the headline unchanged.
%   With no torque every safety is unbounded: its rows and checks hold Inf, shown as
%   '∞ (yük yok)', and the checks are not evaluated (out.zero_load). The design's root
%   method leaves the profile shift out: with a shift its four bending checks are not
%   evaluated and their rows hold NaN.
%
%   Checks: S_H, S_F1, S_F2 (at least SHmin, SFmin); S_H_st, S_F1_st, S_F2_st (at least
%   SHminst, SFminst; where one is empty SHmin, SFmin holds here too, and where one is
%   given the reason of the check says that this torque has a limit of its own); v (at
%   most vmax_ms); eps_alpha (at least 1); undercut1 (x1 at least x_min1), mesh_start1
%   (g_f1 at least 0), root_form1 (dNf1 at least dFf1), and in an external pair the same
%   for gear 2; tip_base2 in an internal pair (da2 at least db2) and trochoid2 (the tip
%   clearance of private trochoid at least 0: the pinion's tip leaving mesh clear of the
%   ring's tip, KHK Gear Technical Reference; below it the pair counts as interference and
%   its strength is not evaluated); pointed1, pointed2
%   (normal tip thickness at least 0); tip_thick1, tip_thick2 (normal tip thickness at least
%   0.4 mn, the least tip of case-carburized teeth by common design practice; a finding,
%   the strength still rated); shift_sum when aw_mm is given (the given shifts
%   no thicker than a_w takes at zero backlash, ISO 21771-1:2024, (77); within 0.0001,
%   the precision a shift is given with, they count as equal); backlash (jn at least
%   jmin_mm) when jmin_mm is given. Backlash rows jt, jn when both thickness deviations
%   are given (ISO 21771-2:2025, 13.3, private backlash).
%   An internal pair has the row radial (private radialClearance): whether it can also be
%   assembled radially, for information, never a finding.
%   The headline is the strength margin, the smallest of the six ratios S/S_min (NaN
%   while one of them is not evaluated). The summary says whether the gears carry the
%   load, which of the six safety factors comes closest to its limit, and the others. Every warning sits on the field that acts and
%   says which way and how far (private resultWarnings), its numbers rounded the safe
%   way (gbd.ui.fmt 'Round'). Every text comes from data/strings/gearpair.csv.

S = gbd.calc.gearpair.spec();
label = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
end
% the centre distance deviation acts only on the backlash, computed when both thickness
% deviations are given: only then is it checked; an invalid one left unused gets a note
devs = [~isempty(in.Asn1_mm), ~isempty(in.Asn2_mm)];
ids = {S.inputs.id};
if ~all(devs)
    ids = setdiff(ids, {'Aa_mm'}, 'stable');
end
[warnings, bad] = gbd.calc.shared.checkInputs(in, S, ids);
if ~all(devs) && ~isempty(gbd.calc.shared.checkInputs(in, S, {'Aa_mm'}))
    Aa = S.inputs(strcmp({S.inputs.id}, 'Aa_mm'));
    warnings(end + 1) = warnOf('gearpair_aa_unused', 'Aa_mm', 'info', {label.Aa_mm}, ...
        {label.Aa_mm, Aa.lo, Aa.hi});
end

GEO = {'pair_type', 'z1', 'z2', 'mn_mm', 'alphan_deg', 'beta_deg', 'b_mm', 'x1', 'x2', ...
    'aw_mm', 'da1_mm', 'da2_mm', 'haP', 'hfP', 'rhofP'};
LOAD = {'T1_Nm', 'KA', 'Kv', 'KHb', 'KHa', 'Kgam', 'Kst', 'ZE', 'sHlim1_MPa', 'sHlim2_MPa', ...
    'sFlim1_MPa', 'sFlim2_MPa', 'YM1', 'YM2', 'ZNT1', 'ZNT2', 'YNT1', 'YNT2', 'ZNTst1', ...
    'ZNTst2', 'YNTst1', 'YNTst2', 'ZLvR', 'fZCa', 'SHmin', 'SFmin', ...
    'SHminst', 'SFminst', 'root_method'};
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
        G = gbd.calc.gearpair.geometry(pairOf(in, internal));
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

% the given shifts against the shift sum a given working centre distance takes: thicker
% teeth than a_w takes cannot be assembled (an internal pair's x2 - x1 below it)
tight = false;
aw0 = NaN;
shiftCheck = [];
if ~isempty(in.aw_mm) && ~any(strcmp(bad, 'aw_mm'))
    sense = 'max';
    given = NaN;
    xsum = NaN;
    if built
        xsum = round(G.xsum_aw, 9);
        given = in.x2 + (1 - 2 * internal) * in.x1;
        if internal
            sense = 'min';
            given = in.x2 - in.x1;
        end
        if abs(given - xsum) <= 1e-4
            given = xsum;
        end
        G0 = gbd.calc.gearpair.geometry(pairOf(in, internal, []));
        aw0 = G0.aw;
    end
    shiftCheck = check('shift_sum', given, xsum, '–', sense, whyGeo);
    tight = strcmp(shiftCheck.state, 'finding');
end

% ---------------------------------------------------------------- backlash
whyJ = whyBack;
if isempty(whyJ) && ~built
    whyJ = whyGeo;
end
if isempty(whyJ) && ~all(devs)
    whyJ = say('gearpair_reason_backlash');
    if any(devs)
        empty = 'Asn2_mm';
        if devs(2)
            empty = 'Asn1_mm';
        end
        warnings(end + 1) = warnOf('gearpair_backlash_inputs', empty, 'info', {}, {label.(empty)});
    end
end
jn = NaN;
backRows = gbd.calc.row();
if isempty(whyJ)
    [jt, jn] = backlash(G, in.Asn1_mm, in.Asn2_mm, in.Aa_mm);
    backRows = [row('jt', 'j_{wt}', jt, 'mm', 'jt', 'ISO 21771-2:2025, (215)–(226)'), ...
        row('jn', 'j_{bn}', jn, 'mm', 'jn', 'ISO 21771-1:2024, (124), (126)')];
    if isnan(jn)
        whyJ = say('gearpair_reason_nan');
    end
end

% conditions outside ISO 6336 (ISO 6336-1:2019, Clause 1): a contact ratio below 1,
% pointed teeth, a tip that meets the mate's root below its involute (interference), no
% backlash (a backlash below a nanometre counts as none; without the deviations, shifts
% too thick for the given a_w)
clash = [false, false];
pointed = [false, false];
if built
    clash(1) = G.g_f1 < 0 || G.dNf1 < G.dFf1;
    if ~internal
        clash(2) = G.g_f2 < 0 || G.dNf2 < G.dFf2;
    end
    pointed = [G.s_an1 < 0, G.s_an2 < 0];
end
% an internal pair: the pinion's tip leaving mesh sweeps through the ring's tip
% (trochoid interference, KHK Gear Technical Reference), an interference too
troch = NaN;
if built && internal
    troch = trochoid(G);
    % whether the pair can also be put together radially: for information only
    c = radialClearance(G);
    how = 'radial_no';
    if isinf(c)
        [c, how] = deal(NaN, 'radial_never');
    elseif isnan(c)
        how = 'radial_none';
    elseif c >= 0
        how = 'radial_yes';
    end
    rows(end + 1) = row('radial', '\delta_{rad}', c, '°', how, ...
        'KHK Gear Technical Reference, (4.11), (4.12)');
end
tipClash = troch < 0;
epsLow = built && G.eps_alpha < 1;
noBacklash = jn <= 1e-9;
outside = any(clash) || tipClash || epsLow || any(pointed) || (tight && isnan(jn)) || noBacklash;
ratable = isempty(whyRate);
noLoad = ratable && in.T1_Nm == 0;
whyStrength = whyRate;
if isempty(whyStrength) && outside
    whyStrength = say('gearpair_reason_scope');
elseif isempty(whyStrength) && all(devs) && ~isempty(whyBack)
    whyStrength = whyBack;          % the deviations given, the backlash not known
end

% ---------------------------------------------------------------- rating
r = [];
rs = [];
if ratable
    n1 = NaN;
    if ~any(strcmp(bad, 'n1_rpm'))
        n1 = in.n1_rpm;
    end
    f = struct('KA', in.KA, 'Kv', in.Kv, 'KHb', in.KHb, 'KHa', in.KHa, 'Kgam', in.Kgam, ...
        'ZNT', in.ZNT1, 'YNT', in.YNT1, 'ZNT2', in.ZNT2, 'YNT2', in.YNT2, 'fZCa', in.fZCa, ...
        'ZLvR', in.ZLvR, 'ZE', in.ZE, 'sHlim1', in.sHlim1_MPa, 'sFlim1', in.sFlim1_MPa, ...
        'sHlim2', in.sHlim2_MPa, 'sFlim2', in.sFlim2_MPa, 'YM1', in.YM1, 'YM2', in.YM2);
    % the size factor of ISO 6336-3 (case-hardened steel), 1 up to mn = 5 mm; its static
    % value is 1
    YX = gbd.calc.shared.sizeFactor(in.mn_mm);
    f.YX = YX;
    fs = f;
    fs.YX = 1;
    fs.ZNT = in.ZNTst1;
    fs.YNT = in.YNTst1;
    fs.ZNT2 = in.ZNTst2;
    fs.YNT2 = in.YNTst2;
    legacy = strcmp(in.root_method, 'design') && in.x1 == 0 && in.x2 == 0 ...
        && isempty(in.aw_mm) && isempty(in.da1_mm) && isempty(in.da2_mm) && in.haP == 1 ...
        && in.hfP == 1.25 && in.b_mm >= 3 * 2.25 * in.mn_mm;
    if legacy
        g = gear_geometry(in.z1, in.z2, in.mn_mm, in.beta_deg, in.b_mm, internal, in.alphan_deg);
        r = iso6336_lite(g, in.T1_Nm, n1, f);
        rs = iso6336_lite(g, in.Kst * in.T1_Nm, n1, fs);
        if YX ~= 1
            % iso6336_lite takes Y_X = 1: the size factor on its rated bending safeties
            r.S_F1 = r.S_F1 * YX;
            r.S_F2 = r.S_F2 * YX;
        end
    else
        % the basic rack of the inputs is the tool's (Method B, ISO 6336-3:2019, 6.2.1 d))
        Gr = G;
        Gr.hfP = in.hfP;
        Gr.rhofP = in.rhofP;
        r = gbd.calc.gearpair.rate(Gr, in.T1_Nm, n1, f, in.root_method);
        rs = gbd.calc.gearpair.rate(Gr, in.Kst * in.T1_Nm, n1, fs, in.root_method);
    end
    r = realOrNaN(r);
    rs = realOrNaN(rs);
    if noLoad
        % no load: the safeties have no bound, shown as ∞ and not evaluated
        for name = {'S_H1', 'S_H2', 'S_H', 'S_F1', 'S_F2'}
            r.(name{1}) = Inf;
            rs.(name{1}) = Inf;
        end
    end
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
end

% the design's root method with a shift: its tooth form factor does not hold
shift = '';
if ratable && strcmp(in.root_method, 'design')
    if in.x1 ~= 0
        shift = 'x1';
    elseif in.x2 ~= 0
        shift = 'x2';
    end
end
% under Method B the ring of an internal pair keeps the design's approach: the same rule
% holds for the ring's shift
ringShift = ratable && internal && strcmp(in.root_method, 'iso_b') && in.x2 ~= 0;
whyF = whyStrength;
if isempty(whyF) && ~isempty(shift)
    whyF = say('gearpair_reason_shift');
end
whyF2 = whyF;
if isempty(whyF2) && ringShift
    whyF2 = say('gearpair_reason_shift');
end
if ratable
    if ~isempty(shift)
        for name = {'Y_FS1', 'Y_FS2', 'sigma_F1', 'sigma_F2', 'S_F1', 'S_F2'}
            r.(name{1}) = NaN;
            rs.(name{1}) = NaN;
        end
    end
    if ringShift
        for name = {'Y_FS2', 'sigma_F2', 'S_F2'}
            r.(name{1}) = NaN;
            rs.(name{1}) = NaN;
        end
    end
    [forces, rating] = ratingRows(r, rs, internal, YX);
    rows = [rows, forces];
end
if isempty(whySpeed)
    rows(end + 1) = row('v', 'v', v, 'm/s', 'v', 'ISO 6336-1:2019, (4)');
end
if ratable
    rows = [rows, rating, fullRows(r, in)];
end

% ---------------------------------------------------------------- checks
values = struct('S_H', NaN, 'S_F1', NaN, 'S_F2', NaN, 'S_H_st', NaN, 'S_F1_st', NaN, 'S_F2_st', NaN);
if isempty(whyStrength)         % rated, inside ISO 6336, loaded, the backlash known
    values = struct('S_H', r.S_H, 'S_F1', r.S_F1, 'S_F2', r.S_F2, 'S_H_st', rs.S_H, ...
        'S_F1_st', rs.S_F1, 'S_F2_st', rs.S_F2);
end
[SHmin, SFmin, SHst, SFst] = deal(NaN);
if ratable
    [SHmin, SFmin] = deal(in.SHmin, in.SFmin);
    [SHst, SFst] = deal(pick(in.SHminst, SHmin), pick(in.SFminst, SFmin));
end
nanWhy = say('gearpair_reason_nan');
checks = [
    check('S_H', values.S_H, SHmin, '–', 'min', pick(whyStrength, nanWhy), noLoad)
    check('S_F1', values.S_F1, SFmin, '–', 'min', pick(whyF, nanWhy), noLoad)
    check('S_F2', values.S_F2, SFmin, '–', 'min', pick(whyF2, nanWhy), noLoad)
    check('S_H_st', values.S_H_st, SHst, '–', 'min', pick(whyStrength, nanWhy), noLoad)
    check('S_F1_st', values.S_F1_st, SFst, '–', 'min', pick(whyF, nanWhy), noLoad)
    check('S_F2_st', values.S_F2_st, SFst, '–', 'min', pick(whyF2, nanWhy), noLoad)
    ].';
own = [false(1, 3), repmat(~isempty(in.SHminst), 1, 1), repmat(~isempty(in.SFminst), 1, 2)];
note = say('gearpair_own_limit');
for k = find(own & ~strcmp({checks.state}, 'not_evaluated'))
    checks(k).reason_tr = [checks(k).reason_tr ' ' note{1}];
    checks(k).reason_en = [checks(k).reason_en ' ' note{2}];
end
vmax = NaN;
if isempty(whySpeed)
    vmax = in.vmax_ms;
end
checks(end + 1) = check('v', v, vmax, 'm/s', 'max', whySpeed);
geo = struct('eps_alpha', NaN, 'x1', NaN, 'x_min1', NaN, 'x2', NaN, 'x_min2', NaN, ...
    'g_f1', NaN, 'g_f2', NaN, 'dNf1', NaN, 'dFf1', NaN, 'dNf2', NaN, 'dFf2', NaN, ...
    'da2', NaN, 'db2', NaN, 's_an1', NaN, 's_an2', NaN);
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
    trochWhy = whyGeo;
    if isempty(trochWhy) && ~(geo.da2 >= geo.db2)
        trochWhy = say('gearpair_reason_notip');
    elseif isempty(trochWhy)
        trochWhy = say('gearpair_reason_notrochoid');
    end
    checks(end + 1) = check('trochoid2', troch, 0, '°', 'min', trochWhy);
end
tipWhy = pick(whyGeo, say('gearpair_reason_notip'));
checks(end + 1) = check('pointed1', geo.s_an1, 0, 'mm', 'min', tipWhy);
checks(end + 1) = check('pointed2', geo.s_an2, 0, 'mm', 'min', tipWhy);
% the least tip of case-carburized teeth, 0.4 mn (common design practice): a thinner tip
% is hardened through and chips; pointed stays the hard limit
sanMin = NaN;
if built
    sanMin = 0.4 * in.mn_mm;
end
checks(end + 1) = check('tip_thick1', geo.s_an1, sanMin, 'mm', 'min', tipWhy);
checks(end + 1) = check('tip_thick2', geo.s_an2, sanMin, 'mm', 'min', tipWhy);
thin = [geo.s_an1, geo.s_an2] < sanMin & ~pointed;

% the shift sum check and the backlash rows, computed before the rating
if ~isempty(shiftCheck)
    checks(end + 1) = shiftCheck;
end
rows = [rows, backRows];
if ~isempty(in.jmin_mm)
    if any(strcmp(bad, 'jmin_mm'))
        checks(end + 1) = check('backlash', NaN, NaN, 'mm', 'min', whyLimit);
    else
        checks(end + 1) = check('backlash', jn, in.jmin_mm, 'mm', 'min', whyJ);
    end
end

% ---------------------------------------------------------------- warnings on the result
shiftInput = S.inputs(strcmp({S.inputs.id}, 'x2'));
R = struct('label', label, 'internal', internal, 'clash', clash, 'epsLow', epsLow, ...
    'pointed', pointed, 'thin', thin, 'trochoid', troch, 'tight', tight, 'aw0', aw0, 'noBacklash', noBacklash, ...
    'shift', shift, 'checks', checks, 'v', v, 'vmax', vmax, 'd1', d1, 'noLoad', noLoad, ...
    'pair', pairOf(in, internal), 'x2max', shiftInput.hi);
if ~built
    G = [];
end
warnings = [warnings, resultWarnings(in, G, R)];
if ringShift
    % the ring's shift under the design's approach: its root is not rated
    warnings(end + 1) = warnOf('gearpair_ring_root_shift', 'x2', 'warning', {}, {label.x2});
elseif ratable && internal && strcmp(in.root_method, 'iso_b')
    % Method B covers the external gears only: the ring keeps the design's approach
    warnings(end + 1) = warnOf('gearpair_ring_root_design', 'root_method', 'info', {}, ...
        {label.root_method});
end

% ---------------------------------------------------------------- headline and summary
[~, at] = ismember({'S_H', 'S_F1', 'S_F2', 'S_H_st', 'S_F1_st', 'S_F2_st'}, {checks.id});
six = checks(at);
ratio = [six.value] ./ [six.limit];
margin = NaN;
if ~any(strcmp({six.state}, 'not_evaluated'))
    margin = min(ratio);
end
out.headline = gbd.calc.shared.headline(say('gearpair_headline'), margin, '–', checks, {'min', 1});
if ~isnan(margin)
    t = summaryOf(six, checks);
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
out.zero_load = noLoad;
if any(isfinite(ratio))
    out.figures = {@(ax, lang) drawSafety(ax, lang, ratio)};
end
end

% ---------------------------------------------------------------- helpers

function R = fullRows(r, in)
% The safety factors of the rating r with the life factor of the full torque for the whole
% life in place of the factors entered: the lower value of the tables at 1e10 cycles, which
% is one for the flank and the root and for every steel of lifeCurve. No row when the
% factors entered are that value.
R = gbd.calc.row();
curve = gbd.std.iso6336.lifeCurve('flank', 'case');
full = curve.Z(end);
if all([in.ZNT1, in.ZNT2, in.YNT1, in.YNT2] == full)
    return
end
list = {
    'S_H_full',  'S_{H,full}',  min(r.S_H1 * full / in.ZNT1, r.S_H2 * full / in.ZNT2), 'ISO 6336-2:2019, (1), (2), Table 5'
    'S_F1_full', 'S_{F1,full}', r.S_F1 * full / in.YNT1,                               'ISO 6336-3:2019, (1), (5), Table 3'
    'S_F2_full', 'S_{F2,full}', r.S_F2 * full / in.YNT2,                               'ISO 6336-3:2019, (2), (5), Table 3'
    };
for k = 1:size(list, 1)
    [id, symbol, value, source] = list{k, :};
    R(end + 1) = row(id, symbol, value, '–', 'full', source); %#ok<AGROW>
end
end

function t = summaryOf(six, checks)
% The summary {tr, en} of a pair whose six safety factors are known: whether it carries
% the load, the factor nearest to its limit with that limit, and the other rated ones, all
% with three significant digits (gbd.ui.fmtShort).
short = @(c) cellfun(@(l) gbd.ui.fmtShort(c.value, l, c.limit), {'tr', 'en'}, 'UniformOutput', false);
[~, k] = min([six.value] ./ [six.limit]);
c = six(k);
of = @(id) short(six(strcmp({six.id}, id)));
switch c.id
    case 'S_H'
        rest = say('gearpair_summary_rest_S_H', of('S_F1'), of('S_F2'));
    case 'S_F1'
        rest = say('gearpair_summary_rest_S_F1', of('S_H'), of('S_F2'));
    case 'S_F2'
        rest = say('gearpair_summary_rest_S_F2', of('S_H'), of('S_F1'));
    otherwise
        rest = say('gearpair_summary_rest_st', of('S_H'), of('S_F1'), of('S_F2'));
end
key = 'gearpair_summary_good';
form = 'near';
if any(strcmp({six.state}, 'finding'))
    key = 'gearpair_summary_bad';
    form = 'below';
elseif any(strcmp({checks.state}, 'finding'))
    key = 'gearpair_summary_other';
    form = 'near_strength';
end
near = say(['gearpair_summary_' form], say(['gearpair_near_' c.id]), short(c), c.limit);
t = say(key, near, rest);
end

function p = pairOf(in, internal, aw)
% The geometry inputs of the pair in (gbd.calc.gearpair.geometry); aw in place of the
% given working centre distance when given.
if nargin < 3
    aw = in.aw_mm;
end
p = struct('z1', in.z1, 'z2', in.z2, 'mn', in.mn_mm, 'alpha_n', in.alphan_deg, ...
    'beta', in.beta_deg, 'b', in.b_mm, 'x1', in.x1, 'x2', in.x2, 'internal', internal, ...
    'haP', in.haP, 'hfP', in.hfP, 'rhofP', in.rhofP, 'aw', aw, 'da1', in.da1_mm, ...
    'da2', in.da2_mm);
end

function c = check(id, value, limit, unit, sense, why, zeroLoad)
% The check id of value against limit; why ({tr, en}) when it cannot be evaluated;
% zeroLoad true for a safety without load: ∞, not evaluated (gbd.calc.shared.limitCheck).
if nargin < 7
    zeroLoad = false;
end
c = gbd.calc.shared.limitCheck(id, say(['gearpair_chk_' id]), value, limit, unit, sense, why, zeroLoad);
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

function r = realOrNaN(r)
% The rating r with every value that is not a real number set to NaN.
for name = reshape(fieldnames(r), 1, [])
    x = r.(name{1});
    if ~isreal(x)
        r.(name{1}) = NaN;
    end
end
end
