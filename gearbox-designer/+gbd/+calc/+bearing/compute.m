function out = compute(in, tried)
%COMPUTE The rolling bearing calculator: ISO 281 rating life with a_ISO, static safety
%   after ISO 76 and the catalogue selector.
%   out = gbd.calc.bearing.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.bearing.spec.
%
%   Check mode: the bearing entered (C, C0, Cu, f0, d, D, n_lim) under the duty, by
%   gbd.calc.bearing.life. An empty Cu takes the rough estimate of ISO 281:2007, B.3.3,
%   (B.18) to (B.21) (an info warning gives its value); an empty n_lim leaves the speed
%   check out. Selector mode: gbd.calc.bearing.select tries every catalogue bearing of
%   the type (C, C0, Cu, f0, D and n_lim of the page are not used), and the aircraft
%   rollers when none of them fits, for its speed or for its load. The result shows its first candidate: the lightest
%   catalogue bearing that fits, else the aircraft bearing to order or the size to ask the
%   maker for, else the nearest one; and one row per candidate with what it fails and by how
%   much. e_C is the lower value of the cleanliness class for the bearing's pitch diameter
%   (ISO 281:2007, Table 13); the oil's viscosity is nuop_cSt, or the Walther fit of nu40
%   and nu100 at Top_C (ASTM D341).
%
%   Checks: life (L_nm at least L10req_h; not evaluated below kappa 0.1, where a_ISO is
%   not defined, nor under a load whose direction the type cannot carry), static (s0 at least s0min), speed, DN (at most DNmax), axial (the type can
%   carry the direction of the load, gbd.calc.bearing.axial), candidates (selector: at least
%   one bearing fits, as it is or to order).
%   Without a published C_u (an aircraft roller, or an empty Cu in the check mode) L_nm rests
%   on the rough estimate of C_u. Such a life never passes: it is a finding when it is too
%   short and otherwise not evaluated, as the maker has to confirm it. Two cases are sure:
%   e_C = 0, where C_u does not count, and a life long enough even with C_u = 0.
%   The speed: n kos at most n_lim for a standard bearing, and for the bearing entered in the
%   check mode, whose maker's limit may be passed only by another design of the bearing (SKF,
%   permissible speed). In the selector a faster one is judged by d n kos against the limit of
%   its cage (gbd.calc.bearing.speed): passed for an aircraft roller, whose maker publishes it
%   for such speeds; not evaluated for any other size, which the maker has to confirm; a
%   finding above the limit of the best cage. In the check mode only with n_lim given.
%   Every finding has a warning that sits on the field to change and says which way, its
%   numbers rounded to the safe side (gbd.calc.shared.advised): in the check mode the life
%   on C_N, the static safety on C0_N, the speed on n_rpm; DN on n_rpm in both
%   modes (unless the speed advice already names the speed that meets it); a load the type
%   cannot carry on the load, with the types that can; the selector's no
%   fit on the field of the nearest candidate's worst criterion (left out where the type is
%   the reason: no size of it would do). A bearing to order or to
%   ask for has a warning on n_rpm with what to write in the order. The headline is the life
%   of the bearing shown against the required one; with none that fits, 0 candidates. The
%   summary says whether the bearing is enough and, with none that fits, why. Every text comes from
%   data/strings/bearing.csv.
%   out = gbd.calc.bearing.compute(in, 'bore') tries the bearings of the bore d_mm alone, as no
%   other can fit the shaft, and leaves the rows of the candidates out: for a calculation that
%   needs the checks and the pick (gbd.audit.run). Both are those of compute(in).
%   Besides the fields of the contract out has pick, that of gbd.calc.bearing.select, with
%   the result '' in the check mode and without a selection. For a bearing without load,
%   whose life is not judged, the result is 'unloaded' and the bearing the lightest one for
%   the bore and the speed; an info warning names it.

boreOnly = nargin > 1 && strcmp(tried, 'bore');
S = gbd.calc.bearing.spec();
F = gbd.calc.bearing.factors();
T = gbd.calc.bearing.catalog();
label = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
end

% ---------------------------------------------------------------- inputs of the mode
BASE = {'brg_mode', 'brg_type'};
[warnings, bad] = gbd.calc.shared.checkInputs(in, S, BASE);
modeOk = ~any(strcmp(bad, 'brg_mode'));
typeOk = ~any(strcmp(bad, 'brg_type'));
check = modeOk && strcmp(char(in.brg_mode), 'check');
type = '';
if typeOk
    type = char(in.brg_type);
end
COMMON = {'d_mm', 'load_spectrum', 'n_rpm', 'Fr0_N', 'Fa0_N', 'kos', 'L10req_h', 's0min', ...
    'reliability', 'DNmax', 'nu40_cSt', 'nu100_cSt', 'Top_C', 'nuop_cSt', 'cleanliness', 'steel', 'shaft_brg_steel'};
if isfield(in, 'shaft_brg_steel') && strcmp(char(in.shaft_brg_steel), 'own')
    COMMON{end + 1} = 'brg_steel_a';     % only a steel of one's own needs a number
end
OWN = {'C_N', 'C0_N', 'Cu_N', 'D_mm', 'nlim_rpm'};
RUN = {};
if strcmp(type, 'cyl_roller')           % tilt and clearance count for this type only
    RUN = {'shaft_tilt_mrad', 'case_tilt_mrad', 'gap_um'};
    COMMON = [COMMON, RUN];
end
if strcmp(type, 'deep_groove')
    OWN{end + 1} = 'f0';
end
if check
    ids = [COMMON, OWN];
else
    ids = [COMMON, {'Dmax_mm', 'Bmax_mm'}];
end
[w, more] = gbd.calc.shared.checkInputs(in, S, ids);
warnings = [warnings, w];
bad = [bad, more];

% the load spectrum: its columns and time shares
spectrum = [1, NaN, NaN];
if ~any(strcmp(bad, 'load_spectrum'))
    t = in.load_spectrum;
    if ~all(ismember({'share_pct', 'Fr_N', 'Fa_N'}, t.Properties.VariableNames))
        warnings(end + 1) = gbd.calc.warn('calc_input_table', 'load_spectrum', 'warning', ...
            say('calc_input_table', label.load_spectrum), ...
            say('calc_input_table_action', label.load_spectrum));
        bad{end + 1} = 'load_spectrum';
    elseif abs(sum(t.share_pct) - 100) > 0.01
        way = 'up';
        if sum(t.share_pct) > 100
            way = 'down';
        end
        warnings(end + 1) = gbd.calc.warn('bearing_spectrum_sum', 'load_spectrum', 'warning', ...
            say('bearing_spectrum_sum_msg', sum(t.share_pct)), ...
            say(['bearing_spectrum_sum_' way '_action'], label.load_spectrum, 100));
        bad{end + 1} = 'load_spectrum';
    else
        spectrum = [t.share_pct / 100, t.Fr_N, t.Fa_N];
    end
end

% the oil's viscosity at its operating temperature
nuGiven = isfield(in, 'nuop_cSt') && ~isempty(in.nuop_cSt);
OIL = {'nu40_cSt', 'nu100_cSt', 'Top_C'};
if nuGiven
    OIL = {'nuop_cSt'};
end
nu = NaN;
if ~any(ismember(OIL, bad))
    nu = gbd.calc.bearing.viscosity(in);
    if any(isnan(nu))
        nu = NaN;
        warnings(end + 1) = gbd.calc.warn('bearing_oil_pair', 'nu40_cSt', 'warning', ...
            say('bearing_oil_pair_msg', in.nu40_cSt, in.nu100_cSt), ...
            say('bearing_oil_pair_action', label.nu40_cSt, in.nu100_cSt));
        bad{end + 1} = 'nu40_cSt';
    end
end

v = @(id) valueOf(in, id, bad);
rel = NaN;
a1 = NaN;
if ~any(strcmp(bad, 'reliability'))
    rel = str2double(extractAfter(char(in.reliability), 1));
    a1 = F.a1.a1(F.a1.reliability_pct == rel);
end
L = struct('spectrum', spectrum, 'n', v('n_rpm'), 'Fr0', v('Fr0_N'), 'Fa0', v('Fa0_N'), ...
    'kos', v('kos'), 'L10req', v('L10req_h'), 's0min', v('s0min'), 'a1', a1, 'ec', NaN, 'nu', nu);
if ~any(ismember({'steel', 'Top_C'}, bad))
    L = gbd.calc.bearing.withHeat(L, in);
end
STEEL = {'shaft_brg_steel', 'brg_steel_a'};
if typeOk && ~any(ismember(STEEL, bad))
    L = gbd.calc.bearing.withSteel(L, in);
end
if ~isempty(RUN) && ~any(ismember(RUN, bad))
    L = gbd.calc.bearing.withTilt(L, in);
end
% a load of zero: the life (all steps without load) or the static safety (no static
% load) has no bound, ∞ and not evaluated; one flag, out.zero_load, for every check and
% the page. Only a dynamic load of zero stops the selection; without static load the
% candidates are chosen on the rest, their static criterion not evaluated.
dynamicZero = all(spectrum(spectrum(:, 1) > 0, 2:3) == 0, 'all');
staticZero = isequal(L.Fr0, 0) && isequal(L.Fa0, 0);
zeroLoad = dynamicZero || staticZero;
cls = '';
if ~any(strcmp(bad, 'cleanliness'))
    cls = char(in.cleanliness);
end

% the inputs each check needs
LIFE = [BASE, {'load_spectrum', 'n_rpm', 'd_mm', 'L10req_h', 'reliability', 'cleanliness', 'steel'}, STEEL, OIL, RUN];
STATIC = [BASE, {'Fr0_N', 'Fa0_N', 's0min'}];
SPEED = [BASE, {'n_rpm', 'kos'}];
DNIDS = [BASE, {'d_mm', 'n_rpm', 'kos', 'DNmax'}];
AXIAL = [BASE, {'load_spectrum', 'Fa0_N'}];
if check
    if strcmp(type, 'deep_groove')
        AXIAL = [AXIAL, {'C0_N', 'd_mm', 'D_mm'}];
    end
    LIFE = [LIFE, OWN(~strcmp(OWN, 'nlim_rpm'))];
    STATIC = [STATIC, {'C0_N'}];
    SPEED = [SPEED, {'nlim_rpm'}];
end
whySel = inputReason(bad, unique([LIFE, STATIC, SPEED, {'DNmax', 'Dmax_mm', 'Bmax_mm'}], 'stable'), label);

% ---------------------------------------------------------------- the bearing
r = [];
b = [];
row = [];
cands = [];
left = 0;                               % the bearings of another bore that were not tried
nearest = [];
shown = [];
ran = false;
estimated = false;
aircraft = false;                       % the bearing shown is an aircraft roller
fast = true;                            % no standard bearing of the bore stands the speed
pick = struct('result', '', 'designation', '', 'cage', '', 'code', '', 'DN', NaN, 'DN_max', NaN, 'sure', true);
if modeOk && typeOk
    kind = char(F.types.kind(F.types.type == type));
    if check
        b = struct('type', type, 'C', v('C_N'), 'C0', v('C0_N'), 'Pu', v('Cu_N'), 'f0', v('f0'), ...
            'd', v('d_mm'), 'D', v('D_mm'), 'n_lim', v('nlim_rpm'));
        estimated = isempty(in.Cu_N);
        if estimated
            b.Pu = gbd.calc.bearing.cuEstimate(kind, b.C0, (b.d + b.D) / 2);
        end
        L.ec = ecOf(F, cls, (b.d + b.D) / 2);
        r = gbd.calc.bearing.life(b, L);
    elseif isempty(whySel)
        ran = true;
        req = struct('type', type, 'd', in.d_mm, 'Dmax', in.Dmax_mm, 'Bmax', in.Bmax_mm, ...
            'cleanliness', cls, 'DNmax', in.DNmax);
        from = T;
        if boreOnly
            from = T(T.d == in.d_mm, :);
            left = sum(T.type == string(type) & T.d ~= in.d_mm);
        end
        [cands, nearest, chosen] = gbd.calc.bearing.select(L, req, from, F);
        fast = ~any(~[cands.confirmed] & arrayfun(@(c) ~ismember('bore', c.reasons), cands) ...
            & [cands.n_need] <= [cands.n_lim]);
        if any([cands.pass] | [cands.order])
            shown = 1;
        else
            shown = nearest;
        end
        if ~isempty(shown)
            aircraft = cands(shown).confirmed;
            row = gbd.calc.bearing.rowOf(cands(shown).designation);
            b = struct('type', type, 'C', row.C, 'C0', row.C0, 'Pu', row.Pu, 'f0', row.f0, ...
                'd', row.d, 'D', row.D, 'n_lim', row.n_lim);
            L.ec = ecOf(F, cls, (b.d + b.D) / 2);
        else
            % no bearing of the bore: the duty alone
            b = struct('type', type, 'C', NaN, 'C0', NaN, 'Pu', NaN, 'f0', NaN, 'd', in.d_mm, ...
                'D', NaN, 'n_lim', NaN);
        end
        r = gbd.calc.bearing.life(b, L);
    end
end

% ---------------------------------------------------------------- rows
rows = gbd.calc.row();
tilt = [];                              % what tilt and clearance do to the life (tiltRows)
if ~isempty(r)
    ctx = struct('type', type, 'kind', kind, 'F', F, 'b', b, 'nu', nu, 'nuGiven', nuGiven, ...
        'in', in, 'rel', rel, 'ec', L.ec, 'check', check, 'estimated', estimated, 'row', row, ...
        'aircraft', aircraft, 'Lnm_est', NaN, 'ft', 1, 'steel', struct('method', {{'', ''}}, 'source', ''));
    if r.a_steel ~= 1
        ctx.steel = gbd.calc.bearing.steelText(in.shaft_brg_steel, type, in.brg_steel_a);
    end
    if isfield(L, 'ft')
        ctx.ft = L.ft(:).';
    end
    if aircraft
        ctx.Lnm_est = cands(shown).Lnm_est;
    end
    rows = resultRows(r, ctx);
    if ran && isempty(shown)
        ids = {rows.id};
        keep = ismember(ids, {'P_eq', 'X', 'Y', 'e', 'nu', 'P0', 'C_req', 'C0_req', 'DN'}) ...
            | ~cellfun(@isempty, regexp(ids, '^P_\d+$', 'once'));
        % a deep groove bearing's load factors need the bearing: those rows are NaN
        known = arrayfun(@(x) ~all(isnan(x.value)), rows);
        rows = rows(keep & known);
    end
    if ~isempty(r.slice)
        [more, tilt] = tiltRows(r, b, L, aircraft, F);
        at = find(strcmp({rows.id}, 'Lnm_h'), 1);
        rows = [rows(1:at), more, rows(at + 1:end)];
    end
    if aircraft && isnan(r.Lnm_h)
        % C_u is not published: what follows from it is left out, L_nm says not known
        rows = rows(~ismember({rows.id}, {'x', 'aISO'}));
    end
end
if ran && ~boreOnly
    rows = [rows, candidateRows(cands, in, L, dynamicZero, staticZero)];
end

% ---------------------------------------------------------------- checks
noBore = {};
if ran && isempty(shown)
    noBore = say('bearing_reason_nobore', in.d_mm);
end
if check
    whyLife = inputReason(bad, LIFE, label);
    whyStatic = inputReason(bad, STATIC, label);
    whySpeed = inputReason(bad, SPEED, label);
else
    whyLife = firstGiven(whySel, noBore);
    whyStatic = whyLife;
    whySpeed = whyLife;
end
if ~modeOk || ~typeOk
    whyLife = inputReason(bad, BASE, label);
    whyStatic = whyLife;
    whySpeed = whyLife;
end
% whether the type can carry the direction of the load
axial = [];
whyAxial = inputReason(bad, AXIAL, label);
if ~isempty(r) && isempty(whyAxial)
    axial = gbd.calc.bearing.axial(type, b, L);
    if strcmp(axial.rule, 'most') && isnan(axial.limit)
        axial = [];                     % the limit needs the bearing
        whyAxial = firstGiven(whySel, noBore);
    end
end
wrong = ~isempty(axial) && ~axial.ok;
if wrong && isempty(whyLife)            % the life counts on a load the bearing carries
    whyLife = say('bearing_reason_wrong_load');
end
if wrong && isempty(whyStatic) && strcmp(axial.rule, 'none')
    whyStatic = say('bearing_reason_wrong_load');
end
lifeValue = NaN;
least = NaN;                            % the life if C_u were 0, where C_u is not known
sure = true;                            % the life does not rest on an estimate of C_u
if isempty(whyLife)
    lifeValue = gbd.calc.bearing.judgedLife(r);
    if aircraft
        lifeValue = cands(shown).life;
        least = cands(shown).Lnm_least;
        sure = cands(shown).sure;
    elseif check && estimated
        b0 = b;
        b0.Pu = 0;
        least = gbd.calc.bearing.judgedLife(gbd.calc.bearing.life(b0, L));
        sure = L.ec == 0 || least >= L.L10req;
    end
    if isnan(lifeValue)
        if r.kappa < 0.1
            whyLife = say('bearing_reason_kappa', short(r.kappa, 0.1));
        else
            whyLife = say('bearing_reason_nan');
        end
    end
end
checks = check_('life', lifeValue, L.L10req, 'h', 'min', whyLife, zeroLoad);
waits = ~sure && strcmp(checks.state, 'pass');      % long enough by the estimate only
if waits
    checks = gbd.calc.check('life', say('bearing_chk_life'), 'not_evaluated', lifeValue, L.L10req, 'h', ...
        say('bearing_reason_life_estimate', advised(lifeValue, 'down'), L.L10req, advised(least, 'down')));
elseif ~sure && strcmp(checks.state, 'finding')
    checks = noted(checks, say('bearing_note_life_estimate'));
elseif isfinite(least) && L.ec > 0 && strcmp(checks.state, 'pass')
    checks = noted(checks, say('bearing_note_life_least', advised(least, 'down')));
end
if strcmp(type, 'cyl_roller') && ~strcmp(checks.state, 'not_evaluated')
    if isempty(r.slice)
        checks = noted(checks, say('bearing_note_no_tilt'));
    elseif ~isempty(tilt) && isfinite(tilt.life)
        checks = noted(checks, tilt.note);
    end
end
if isempty(whyStatic)
    checks(end + 1) = check_('static', r.s0, L.s0min, '–', 'min', whyStatic, zeroLoad);
else
    checks(end + 1) = check_('static', NaN, NaN, '–', 'min', whyStatic);
end
iSpeed = [];
speed = struct('state', '');
if ~check || ~isempty(in.nlim_rpm)
    iSpeed = numel(checks) + 1;
    if isempty(whySpeed)
        speed = gbd.calc.bearing.speed(type, b.d, r.n_need, b.n_lim);
    end
    if ~isempty(whySpeed)
        checks(iSpeed) = check_('speed', NaN, NaN, 'rpm', 'max', whySpeed);
    elseif check || strcmp(speed.state, 'standard')
        checks(iSpeed) = check_('speed', r.n_need, b.n_lim, 'rpm', 'max', {});
    else
        checks(iSpeed) = cageCheck(speed, aircraft, fast);
    end
end
if ~isempty(tilt)
    checks(end + 1) = check_('tilt', tilt.total, 1000 * tilt.LIMIT, 'mrad', 'max', {});
end
whyDN = inputReason(bad, DNIDS, label);
checks(end + 1) = check_('DN', v('d_mm') * L.n * L.kos, v('DNmax'), 'mm·rpm', 'max', whyDN);
dnState = checks(end).state;
[key, sense] = deal('chk_axial', 'max');      % its label says what the type needs
if any(strcmp(type, {'four_point', 'angular_40'}))
    [key, sense] = deal('axial_least', 'min');
elseif strcmp(type, 'deep_groove')
    key = 'axial_most';
end
if isempty(axial)
    checks(end + 1) = check_('axial', NaN, NaN, 'N', sense, firstGiven(whyAxial, whySel));
else
    checks(end + 1) = check_('axial', axial.value, axial.limit, 'N', sense, {});
end
name = say(['bearing_' key]);
[checks(end).label_tr, checks(end).label_en] = name{:};
npass = 0;
fits = false;                           % a bearing fits, as it is or to order
if ~check
    whyCands = whySel;
    if ~modeOk || ~typeOk
        whyCands = inputReason(bad, BASE, label);
    end
    count = NaN;
    if ran && dynamicZero && isempty(whyCands)
        % no load: a candidate's life or static safety is ∞, so whether it fits is not
        % judged (gbd.ui.notEvaluated)
        whyCands = gbd.ui.notEvaluated(Inf, gbd.ui.causeOf(dynamicZero));
        if ~strcmp(chosen.result, 'none')
            pick = chosen;
            pick.result = 'unloaded';
        end
    elseif ran
        pick = chosen;
        npass = sum([cands.pass]);
        fits = ~strcmp(pick.result, 'none');
        count = npass;
        if strcmp(pick.result, 'order') && pick.sure
            count = sum([cands.order] & [cands.confirmed] & [cands.sure]);
        elseif strcmp(pick.result, 'order')
            count = NaN;
            whyCands = say('bearing_reason_order_open', pick.designation);
        elseif strcmp(pick.result, 'ask')
            count = NaN;
            whyCands = say('bearing_reason_ask', pick.designation);
        end
        % the nearest one is the bearing shown: r is its life
        if ~fits && ~isempty(nearest) && isnan(cands(nearest).life) ...
                && isfinite(r.kappa) && r.kappa < 0.1
            whyCands = say('bearing_reason_kappa_cands');
            count = NaN;
        end
    end
    checks(end + 1) = check_('candidates', count, 1, '–', 'min', whyCands);
    if staticZero && ~strcmp(checks(end).state, 'not_evaluated')
        % chosen without the static criterion: say so
        note = say('bearing_static_unjudged');
        checks(end).reason_tr = [checks(end).reason_tr ' ' note{1}];
        checks(end).reason_en = [checks(end).reason_en ' ' note{2}];
    end
end

% ---------------------------------------------------------------- warnings on the result
if check && estimated && isfinite(b.Pu) && L.ec ~= 0      % for e_C = 0 C_u does not count
    severity = 'info';
    if waits
        severity = 'warning';           % the life check waits for this value
    end
    warnings(end + 1) = gbd.calc.warn('bearing_cu_estimated', 'Cu_N', severity, ...
        say('bearing_cu_estimated_msg', short(b.Pu)), say('bearing_cu_estimated_action', label.Cu_N));
end
if strcmp(type, 'four_point')
    warnings(end + 1) = gbd.calc.warn('bearing_qj_design_p0', 'Fa0_N', 'info', ...
        say('bearing_qj_design_p0_msg'), say('bearing_qj_design_p0_action', label.Fa0_N));
end
if ~isempty(r) && ~isempty(b) && isfinite(r.kappa) && r.kappa < 0.1
    msg = say('bearing_kappa_low_msg', short(r.kappa, 0.1), short(min(nu)), short(r.nu1));
    if nuGiven
        warnings(end + 1) = gbd.calc.warn('bearing_kappa_low', 'nuop_cSt', 'warning', msg, ...
            say('bearing_kappa_low_nu_action', label.nuop_cSt, advised(0.1 * r.nu1, 'up')));
    else
        Tmax = waltherT(in.nu40_cSt, in.nu100_cSt, 0.1 * r.nu1);
        warnings(end + 1) = gbd.calc.warn('bearing_kappa_low', 'Top_C', 'warning', msg, ...
            say('bearing_kappa_low_action', label.Top_C, advised(Tmax, 'down'), ...
            advised(0.1 * r.nu1, 'up')));
    end
end
lifeCheck = checks(1);
if check && strcmp(lifeCheck.state, 'finding')
    p = F.types.p(F.types.type == type);
    action = say('bearing_life_short_action', advised(b.C * (L.L10req / lifeValue)^(1 / p), 'up'));
    if isfield(L, 'a_steel') && L.a_steel == 1          % what the better steel makes of this life
        M = L;
        M.a_steel = gbd.calc.bearing.steel('cevm', type).a;
        action = joined(action, say('bearing_life_short_steel', ...
            advised(gbd.calc.bearing.judgedLife(gbd.calc.bearing.life(b, M)), 'down')));
    end
    warnings(end + 1) = gbd.calc.warn('bearing_life_short', 'C_N', 'warning', ...
        say('bearing_life_short_msg', short(lifeValue, L.L10req), L.L10req), action);
end
if ~isempty(r) && r.a_steel ~= 1                        % is the life asked for a catalogue life?
    warnings(end + 1) = gbd.calc.warn('bearing_steel', 'L10req_h', 'info', say('bearing_steel_msg'), ...
        say('bearing_steel_action'));
end
wrongType = wrong && ~strcmp(axial.rule, 'most');
if wrong && (check || wrongType)
    warnings = [warnings, axialWarnings(type, axial, L, label)];
end
% the bearing entered: s0 = C0/P0, so the C0 that meets s0,min
iStatic = strcmp({checks.id}, 'static');
if check && strcmp(checks(iStatic).state, 'finding')
    warnings(end + 1) = gbd.calc.warn('bearing_static_low', 'C0_N', 'warning', ...
        say('bearing_static_low_msg', short(r.s0, L.s0min), L.s0min), ...
        say('bearing_static_low_action', label.C0_N, advised(b.C0 * L.s0min / r.s0, 'up')));
end
if check && strcmp(speed.state, 'no') && ~(v('DNmax') < speed.DN_best)     % else that of DN, below
    warnings(end + 1) = gbd.calc.warn('bearing_speed_high', 'n_rpm', 'warning', ...
        say('bearing_speed_high_msg', speed.DN, speed.DN_best), speedAction(speed, in, label));
elseif check && strcmp(speed.state, 'order')
    warnings(end + 1) = gbd.calc.warn('bearing_speed_order', 'n_rpm', 'warning', ...
        say('bearing_speed_order_msg', short(r.n_need, b.n_lim), b.n_lim), ...
        joined(say('bearing_speed_order_action', cageName(speed), label.n_rpm, advised(b.n_lim / in.kos, 'down')), ...
        special(speed)));
end
% the selection is judged when the candidates check is evaluated
judged = ran && isempty(whyCands);
if any(strcmp(pick.result, {'order', 'ask'}))
    warnings(end + 1) = orderWarning(pick, cands(1), row, r, type, L, rel, fast);
elseif judged && ~fits && ~(wrongType && ~isempty(nearest))
    warnings(end + 1) = noFit(cands, nearest, T, in, L, label, req, F);
elseif strcmp(pick.result, 'unloaded')
    kind = 'standard';
    args = {pick.designation};
    if ~isempty(pick.cage)
        kind = 'fast';
        args{2} = cageName(speed);
    end
    warnings(end + 1) = gbd.calc.warn('bearing_unloaded', 'load_spectrum', 'info', ...
        say('bearing_unloaded_msg'), say(['bearing_unloaded_' kind '_action'], args{:}));
end
% DN = d n kos above the design's limit, unless a speed warning on n_rpm already names the
% speed that meets it
dnNamed = any(strcmp({warnings.field}, 'n_rpm') & ismember({warnings.code}, {'bearing_speed_high', 'bearing_no_fit'}));
if strcmp(dnState, 'finding') && ~dnNamed
    warnings(end + 1) = gbd.calc.warn('bearing_dn_high', 'n_rpm', 'warning', ...
        say('bearing_dn_high_msg', short(in.d_mm * in.n_rpm * in.kos, in.DNmax), in.DNmax), ...
        say('bearing_dn_high_action', label.n_rpm, advised(in.DNmax / (in.d_mm * in.kos), 'down'), ...
        advised(in.DNmax / (in.n_rpm * in.kos), 'down')));
end

% ---------------------------------------------------------------- headline and summary
limit = {'min', L.L10req};
unit = 'h';
value = lifeValue;
if check
    head = say('bearing_headline_check');
elseif ran && npass > 0
    head = say('bearing_headline_select', cands(1).designation);
    value = cands(1).life;
elseif strcmp(pick.result, 'order') && pick.sure
    head = say('bearing_headline_order_sure', pick.designation);
elseif any(strcmp(pick.result, {'order', 'ask'}))
    head = say(['bearing_headline_' pick.result], pick.designation);
elseif judged
    head = say('bearing_headline_nofit');
    [value, unit, limit] = deal(0, '–', {'min', 1});
else
    head = say('bearing_headline_open');
    value = NaN;
end
if isnan(limit{2})
    out.headline = gbd.calc.shared.headline(head, value, unit, checks);
else
    out.headline = gbd.calc.shared.headline(head, value, unit, checks, limit);
end
first = checks(find(strcmp({checks.state}, 'not_evaluated'), 1));
if check && isfinite(lifeValue)
    % a static safety without static load reads ∞ with its reason
    s0 = short(r.s0, L.s0min);
    if ~isfinite(r.s0)
        s0 = arrayfun(@(lang) gbd.ui.valueText(r.s0, lang{1}, 'Cause', gbd.ui.causeOf(zeroLoad)), ...
            {'tr', 'en'}, 'UniformOutput', false);
    end
    t = say('bearing_summary_check', short(lifeValue, L.L10req), L.L10req, short(r.L10h), s0);
    if any(strcmp({checks.state}, 'finding'))
        t = say('bearing_summary_check_bad', failing(checks), t);
    elseif ~isempty(first)
        t = say('bearing_summary_check_open', t);
    else
        t = say('bearing_summary_check_good', t);
    end
elseif ran && npass > 0
    c = cands(1);
    t = say('bearing_summary_select', c.designation, short(c.mass), short(c.life, L.L10req), L.L10req, ...
        numel(cands) + left, npass);
elseif strcmp(pick.result, 'order') && ~pick.sure
    t = say('bearing_summary_order_open', pick.designation, advised(lifeValue, 'down'), L.L10req, cageName(speed));
elseif any(strcmp(pick.result, {'order', 'ask'}))
    t = say(['bearing_summary_' pick.result], pick.designation, short(lifeValue, L.L10req), L.L10req, ...
        cageName(speed));
elseif judged && ~isempty(nearest)
    c = cands(nearest);
    t = say('bearing_summary_nofit', numel(cands) + left, c.designation, ...
        reasonText(c, gbd.calc.bearing.rowOf(c.designation), in, L));
elseif judged
    t = say('bearing_summary_nobore', in.d_mm);
elseif dynamicZero
    % no load: the life has no bound, which is no failure to compute it
    t = say('value_reason_zero_load');
else
    t = say('bearing_summary_none', {first.reason_tr, first.reason_en});
end
out.summary_tr = t{1};
out.summary_en = t{2};
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = {};
out.zero_load = zeroLoad;
out.pick = pick;
if ran && any(isfinite([cands.Lnm_h]) & [cands.Lnm_h] > 0)
    out.figures = {@(ax, lang) drawCandidates(ax, lang, cands, L.L10req)};
end
end

% ---------------------------------------------------------------- rows

function R = resultRows(r, c)
% The rows of the life result r of the bearing c.b of type c.type.
F = c.F;
ty = F.types(F.types.type == c.type, :);
deep = strcmp(c.type, 'deep_groove');
roller = strcmp(c.kind, 'roller');
if deep
    factorSrc = srcOf(F.xy.source_url(1), F.xy.read_date(1));
else
    factorSrc = srcOf(ty.source_url, ty.read_date);
end
if roller
    pSrc = ['ISO 281:2007, (15); ' factorSrc];
else
    pSrc = ['ISO 281:2007, (3); ' factorSrc];
end
if deep
    mX = say('bearing_m_X_deep');
    mY = say('bearing_m_Y_deep');
    mE = say('bearing_m_e_deep');
elseif roller
    mX = say('bearing_m_xy_roller');
    mY = mX;
    mE = say('bearing_m_e_roller');
else
    mX = say('bearing_m_xy_type', ty.e, ty.X1, ty.Y1, ty.X2, ty.Y2);
    mY = mX;
    mE = say('bearing_m_e_type');
end
if c.nuGiven
    mNu = say('bearing_m_nu_given');
    srcNu = 'ISO 281:2007, 9.3.3.3';
else
    mNu = say('bearing_m_nu_walther', c.in.nu40_cSt, c.in.nu100_cSt, c.in.Top_C);
    if ~isscalar(c.nu)
        mNu = say('bearing_m_nu_steps', c.in.nu40_cSt, c.in.nu100_cSt);
    end
    srcNu = 'ASTM D341 (Walther)';
end
if strcmp(c.type, 'four_point')
    mP0 = say('bearing_m_P0_qj');
else
    mP0 = say('bearing_m_P0', ty.X0, ty.Y0);
end
if roller
    srcP0 = 'ISO 76:2006, (13)–(15)';
    srcA = 'ISO 281:2007, 9.3.3.4, (34)–(36)';
else
    srcP0 = 'ISO 76:2006, (5), (6), Table 2';
    srcA = 'ISO 281:2007, 9.3.3.4, (31)–(33)';
end
mLnm = say('bearing_m_Lnm');
mC = say('bearing_m_C_req');
if r.a_steel ~= 1
    mLnm = say('bearing_m_Lnm_steel');
    mC = say('bearing_m_C_req_steel');
end
if c.aircraft
    mCu = say('bearing_m_Cu_unknown');
    srcCu = srcOf(c.row.source_url, c.row.read_date);
    if isnan(c.Lnm_est)                 % the oil is too thin for any a_ISO
        mLnm = say('bearing_reason_kappa', short(r.kappa, 0.1));
    elseif isnan(r.Lnm_h)
        mLnm = say('bearing_m_Lnm_unknown', advised(c.Lnm_est, 'down'));
    end
elseif ~c.check
    % the shown bearing's catalogue row (none: the duty alone, without this row)
    mCu = say('bearing_m_Cu_catalogue');
    srcCu = 'ISO 281:2007, (26)';
    if ~isempty(c.row)
        srcCu = srcOf(c.row.source_url, c.row.read_date);
    end
elseif c.estimated
    mCu = say(['bearing_m_Cu_estimate_' c.kind]);
    srcCu = 'ISO 281:2007, B.3.3, (B.18)–(B.21)';
else
    mCu = say('bearing_m_Cu_given');
    srcCu = 'ISO 281:2007, (26)';
end
ecSrc = srcOf(F.ec.source_url(1), F.ec.read_date(1));
a1Src = srcOf(F.a1.source_url(1), F.a1.read_date(1));
life = 'ISO 281:2007, (4), (16)';
miner = 'ISO 281:2007, (23); Lynwander, Gear Drive Systems, p. 170';
Dpw = (c.b.d + c.b.D) / 2;
SKF_SPEED = ['https://www.skf.com/group/products/rolling-bearings/roller-bearings/cylindrical-roller-bearings/' ...
    'single-row-cylindrical-roller-bearings/permissible-speed (2026-12-22)'];

R = gbd.calc.row();
for j = 1:numel(r.P)
    R(end + 1) = gbd.calc.row(sprintf('P_%d', j), say('bearing_r_P', j), sprintf('P_{%d}', j), ...
        r.P(j), 'N', say('bearing_m_P'), pSrc); %#ok<AGROW>
end
list = {
    'P_eq',   'P_{eq}',          r.P_eq,       'N',      say('bearing_m_P_eq'),        'Lynwander, Gear Drive Systems, p. 170'
    'X',      'X',               r.X.',        '–',      mX,                           pSrc
    'Y',      'Y',               r.Y.',        '–',      mY,                           pSrc
    'e',      'e',               r.e.',        '–',      mE,                           pSrc
    'L10',    'L_{10}',          r.L10,        '10⁶',    say('bearing_m_L10'),         life
    'L10h',   'L_{10h}',         r.L10h,       'h',      say('bearing_m_L10h'),        life
    'nu',     '\nu',             c.nu.',       'mm²/s',  mNu,                          srcNu
    'nu1',    '\nu_1',           r.nu1,        'mm²/s',  say('bearing_m_nu1', Dpw),    'ISO 281:2007, 9.3.3.3, (28), (29)'
    'kappa',  '\kappa',          c.nu.' / r.nu1, '–',      say('bearing_m_kappa'),       'ISO 281:2007, (27)'
    'x',      'e_{C} C_{u}/P',   r.x.',        '–',      say('bearing_m_x', c.ec),     ['ISO 281:2007, (26); ' ecSrc]
    'aISO',   'a_{ISO}',         r.aISO.',     '–',      say(['bearing_m_aISO_' c.kind]), srcA
    'a1',     'a_1',             r.a1,         '–',      say('bearing_m_a1', c.rel),   a1Src
    'ft',     'f_t',             c.ft,         '–',      say('bearing_m_ft'),          'NSK, Technical Insight TI/E/0102; NASA TM-102529, (2)'
    'a_S',    'a_S',             r.a_steel,    '–',      c.steel.method,               c.steel.source
    'Lnm_h',  'L_{nm}',          r.Lnm_h,      'h',      mLnm,                         miner
    'P0',     'P_0',             r.P0,         'N',      mP0,                          srcP0
    's0',     's_0',             r.s0,         '–',      say('bearing_m_s0'),          'ISO 76:2006, (19)'
    'C_req',  'C_{req}',         r.C_req,      'N',      mC,                           life
    'C0_req', 'C_{0,req}',       r.C0_req,     'N',      say('bearing_m_C0_req'),      'ISO 76:2006, (19)'
    'DN',     'DN',              r.DN,         'mm·rpm', say('bearing_m_DN'),          'Lynwander, Gear Drive Systems, p. 146'
    'ndm',    'n d_{m}',         r.n_need * Dpw, 'mm·rpm', say('bearing_m_ndm'),       SKF_SPEED
    'Cu',     'C_u',             c.b.Pu,       'N',      mCu,                          srcCu
    };
for k = 1:size(list, 1)
    [id, symbol, value, unit, method, source] = list{k, :};
    if any(strcmp(id, {'ft', 'a_S'})) && all(value == 1)
        continue                            % no heat above 150 °C, catalogue steel: nothing to say
    end
    R(end + 1) = gbd.calc.row(id, say(['bearing_r_' id]), symbol, value, unit, method, source); %#ok<AGROW>
end
end

function [R, t] = tiltRows(r, b, L, aircraft, F)
% The rows on tilt and clearance of the life result r of the roller bearing b, and what the
% checks say of them: t.life the life with both [h], t.total the tilt at the largest load
% [mrad], t.LIMIT the largest one the method holds for [rad], t.note the sentence that names
% what costs most. An aircraft roller's fatigue load limit is estimated as in the selector.
SRC = 'ISO 16281:2025, 4.3, (17)–(34)';
[s, q] = deal(r.slice{:});
if aircraft
    s.C_u = gbd.calc.bearing.cuEstimate(char(F.types.kind(F.types.type == "cyl_roller")), b.C0, (b.d + b.D) / 2);
end
part = sum(q.share);
t = struct('life', NaN, 'total', 1000 * max(q.tilt), 'LIMIT', gbd.audit.limit('roller_tilt', 'N') / 60 * pi / 180, 'note', {{'', ''}});
R = gbd.calc.row('psi', say('bearing_r_psi'), '\psi', t.total, 'mrad', say('bearing_m_psi', ...
    short(1000 * L.tilt_load), short(1000 * L.tilt_case)), srcTilt());
R(end + 1) = gbd.calc.row('L10r_h', say('bearing_r_L10r_h'), 'L_{10r}', r.L10r_h, 'h', say('bearing_m_L10r_h'), SRC);
if ~(q.kappa >= 0.1)
    return                              % the oil is too thin for any life with it
end
e = gbd.calc.bearing.sliceEffects(s, q, L.L10req * part / L.a1);
hours = L.a1 / part;
t.life = hours * e.life;
method = say('bearing_m_Lnmr_h', s.Z, short(s.D_w), short(s.L_w));
if aircraft
    method = joined(method, say('bearing_m_Lnmr_estimate'));
end
R(end + 1) = gbd.calc.row('Lnmr_h', say('bearing_r_Lnmr_h'), 'L_{nmr}', t.life, 'h', method, SRC);
for name = {'tilt', 'gap', 'oil'}
    R(end + 1) = gbd.calc.row(['no_' name{1}], say(['bearing_r_no_' name{1}]), 'L_{nmr}', ...
        hours * e.without.(name{1}), 'h', say('bearing_m_without'), SRC); %#ok<AGROW>
end
if isnan(e.tilt_most)
    m = say('bearing_m_tilt_none', L.L10req);
elseif 1000 * (e.tilt_most + L.tilt_load) >= 1000 * t.LIMIT - 1e-6
    m = say('bearing_m_tilt_range');
else
    m = say('bearing_m_tilt_most', L.L10req);
end
R(end + 1) = gbd.calc.row('tilt_most', say('bearing_r_tilt_most'), '\psi_{h,max}', 1000 * e.tilt_most, 'mrad', m, SRC);
worst = e.factor.(e.worst);
if t.life > r.Lnm_h
    t.note = say('bearing_note_longer', short(t.total), short(1000 * q.gap), short(t.life));
elseif worst > 1.05
    t.note = say(['bearing_note_most_' e.worst], short(t.total), short(1000 * q.gap), short(hours * e.without.(e.worst)));
else
    t.note = say('bearing_note_most_none', short(t.total), short(1000 * q.gap));
end
end

function s = srcTilt()
% The source of the slope of a shaft on two supports.
s = 'Shigley, Mechanical Engineering Design, 10th ed., Table A-9';
end

function R = candidateRows(cands, in, L, dynamicZero, staticZero)
% One row per candidate of the selector: its life, what it fails and by how much, and the
% page it was read from. The life is the one the bearing is judged by.
% Without dynamic load it is ∞: a candidate that fails nothing else is not judged to fit,
% its note the reason (gbd.ui.notEvaluated). Without static load its static safety is ∞: its
% static criterion is not evaluated, and its note says so (bearing_static_unjudged).
R = gbd.calc.row();
ids = matlab.lang.makeUniqueStrings(arrayfun(@(c) ['cand_' regexprep(c.designation, ...
    '[^A-Za-z0-9]', '')], cands, 'UniformOutput', false));
for k = 1:numel(cands)
    c = cands(k);
    t = gbd.calc.bearing.rowOf(c.designation);
    name = say('bearing_r_cand', c.designation, c.mass);
    if c.confirmed
        name = say('bearing_r_cand_aero', c.designation);
    end
    R(end + 1) = gbd.calc.row(ids{k}, name, 'L_{nm}', c.life, 'h', ...
        reasonText(c, t, in, L, dynamicZero, staticZero), srcOf(t.source_url, t.read_date)); %#ok<AGROW>
end
end

function t = reasonText(c, row, in, L, dynamicZero, staticZero)
% What the candidate c (of the table row row) fails, with its numbers, a sentence for each,
% {tr, en}; 'fits' when it fails nothing, or without dynamic load (its life ∞) the reason it is not
% judged; without static load (its static safety ∞) the note that its static criterion
% is not evaluated. A bearing of the bore too fast for its catalogue also says the cage it
% would need as an aircraft bearing; an aircraft roller to order says its life and its cage.
if nargin < 5
    dynamicZero = false;
    staticZero = false;
end
parts = {};
for reason = reshape(c.reasons, 1, [])
    switch reason{1}
        case 'bore'
            parts{end + 1} = say('bearing_why_bore', row.d, in.d_mm); %#ok<AGROW>
        case 'envelope'
            if ~isempty(in.Dmax_mm) && row.D > in.Dmax_mm
                parts{end + 1} = say('bearing_why_envelope_D', row.D, in.Dmax_mm); %#ok<AGROW>
            end
            if ~isempty(in.Bmax_mm) && row.B > in.Bmax_mm
                parts{end + 1} = say('bearing_why_envelope_B', row.B, in.Bmax_mm); %#ok<AGROW>
            end
        case 'axial'
            args = {short(c.axial.value), advised(c.axial.limit, wayOf(c.axial.rule))};
            if strcmp(c.axial.rule, 'none')
                args(2) = [];
            end
            parts{end + 1} = say(['bearing_why_axial_' c.axial.rule], args{:}); %#ok<AGROW>
        case 'life'
            if c.confirmed
                parts{end + 1} = aircraftLife(c, L); %#ok<AGROW>
            elseif isnan(c.Lnm_h)
                parts{end + 1} = say('bearing_why_kappa'); %#ok<AGROW>
            else
                parts{end + 1} = say('bearing_why_life', short(c.life, L.L10req), L.L10req); %#ok<AGROW>
            end
        case 'static'
            parts{end + 1} = say('bearing_why_static', short(c.s0, L.s0min), L.s0min); %#ok<AGROW>
        case 'speed'
            key = 'bearing_why_speed';
            if strcmp(c.speed.by, 'design')
                key = 'bearing_why_speed_design';
            end
            parts{end + 1} = say(key, c.speed.DN, c.speed.DN_best); %#ok<AGROW>
    end
end
if strcmp(c.speed.state, 'order') && ~any(strcmp(c.reasons, 'bore'))
    if c.confirmed && c.order
        if ~dynamicZero
            parts{end + 1} = aircraftLife(c, L);
        end
        parts{end + 1} = say('bearing_why_order', cageName(c.speed));
    elseif ~c.confirmed
        parts{end + 1} = say('bearing_why_ask', short(c.n_need, c.n_lim), c.n_lim, cageName(c.speed));
    end
end
if isempty(parts) && dynamicZero
    t = gbd.ui.notEvaluated(Inf, gbd.ui.causeOf(dynamicZero));
    return
elseif isempty(parts)
    parts = {say('bearing_fits')};
end
if staticZero
    parts{end + 1} = say('bearing_static_unjudged');
end
t = {strjoin(cellfun(@(p) p{1}, parts, 'UniformOutput', false), ' '), ...
    strjoin(cellfun(@(p) p{2}, parts, 'UniformOutput', false), ' ')};
end

function t = aircraftLife(c, L)
% The life of the aircraft roller c against the required one and what it rests on, {tr, en}.
if isnan(c.life)
    t = say('bearing_why_kappa');
elseif ~c.sure
    t = say('bearing_why_life_estimate', advised(c.life, 'down'), L.L10req);
elseif isnan(c.Lnm_h)
    t = say('bearing_why_life_least', advised(c.life, 'down'), L.L10req);
else
    t = say('bearing_why_life', short(c.life, L.L10req), L.L10req);
end
end

function way = wayOf(rule)
% How a limit of the axial load is rounded: up for a least load, else down.
way = 'down';
if strcmp(rule, 'least')
    way = 'up';
end
end

% ---------------------------------------------------------------- checks and warnings

function c = check_(id, value, limit, unit, sense, why, zeroLoad)
% The check id of value against limit; why ({tr, en}) when it cannot be evaluated, and
% then neither value nor limit is shown; zeroLoad true for a life or safety without load
% (gbd.calc.shared.limitCheck).
if nargin < 7
    zeroLoad = false;
end
if ~isempty(why)
    value = NaN;
    limit = NaN;
end
c = gbd.calc.shared.limitCheck(id, say(['bearing_chk_' id]), value, limit, unit, sense, why, zeroLoad);
end

function c = cageCheck(s, aircraft, fast)
% The speed check of a bearing faster than its catalogue allows, s that of
% gbd.calc.bearing.speed: d n kos against the limit of its cage. fast is false for an
% aircraft roller at a speed that a standard bearing would stand too.
label = say('bearing_chk_speed_cage');
c = gbd.calc.shared.limitCheck('speed', label, s.DN, s.DN_max, 'mm·rpm', 'max', {});
if strcmp(s.state, 'no')
    note = say('bearing_speed_no_note', cageName(s));
elseif aircraft && ~fast && s.DN <= 1e6
    note = say('bearing_speed_slow_note', cageName(s), s.page);
elseif aircraft
    note = say('bearing_speed_order_note', cageName(s), s.page);
else
    why = say('bearing_reason_speed_ask', s.DN, cageName(s), s.DN_max, s.page);
    c = gbd.calc.check('speed', label, 'not_evaluated', s.DN, s.DN_max, 'mm·rpm', why);
    return
end
c = noted(c, note);
end

function c = noted(c, note)
% The check c with the sentence note ({tr, en}) after its reason.
c.reason_tr = [c.reason_tr ' ' note{1}];
c.reason_en = [c.reason_en ' ' note{2}];
end

function W = axialWarnings(type, a, L, label)
% The warnings on a load the type cannot carry, a that of gbd.calc.bearing.axial: what is
% wrong, and what helps, the types that carry this load by name.
names = carriers(type, L);
duty = L.spectrum(L.spectrum(:, 1) > 0, :);
W = gbd.calc.warn();
switch type
    case 'cyl_roller'
        for f = {'load_spectrum', max(duty(:, 3)); 'Fa0_N', L.Fa0}.'
            if f{2} > 0
                W(end + 1) = gbd.calc.warn('bearing_roller_axial', f{1}, 'warning', ...
                    say('bearing_roller_axial_msg', short(f{2})), ...
                    joined(say('bearing_roller_axial_action', label.(f{1}), 0), names)); %#ok<AGROW>
            end
        end
    case 'four_point'
        W = gbd.calc.warn('bearing_axial_small', a.field, 'warning', ...
            say('bearing_axial_small_msg', short(a.value), short(a.Fr), a.factor), ...
            joined(say('bearing_axial_small_action'), names));
    case 'angular_40'
        W = gbd.calc.warn('bearing_axial_pair', a.field, 'warning', ...
            say('bearing_axial_pair_msg', short(a.limit), short(a.value)), ...
            joined(say('bearing_axial_pair_action', label.(a.field), advised(a.limit, 'up')), names));
    case 'deep_groove'
        W = gbd.calc.warn('bearing_axial_large', a.field, 'warning', ...
            say('bearing_axial_large_msg', short(a.value), advised(a.limit, 'down'), a.factor), ...
            joined(say('bearing_axial_large_action', advised(a.value / a.factor, 'up')), names));
end
end

function t = carriers(type, L)
% The other types that carry the load L in its direction, by name, {tr, en}; '' for none. A
% deep groove bearing counts when the largest one of the catalogue carries it.
types = {'deep_groove', 'cyl_roller', 'four_point', 'angular_40'};
T = gbd.calc.bearing.catalog();
b = struct('C0', max(T.C0(T.type == "deep_groove")), 'd', 100, 'D', 1000);
types = types(cellfun(@(x) ~strcmp(x, type) && gbd.calc.bearing.axial(x, b, L).ok, types));
t = {'', ''};
if ~isempty(types)
    t = cellfun(@(l) strjoin(cellfun(@(x) gbd.ui.str(['choice_brg_type_' x], l), types, ...
        'UniformOutput', false), ', '), {'tr', 'en'}, 'UniformOutput', false);
    t = say('bearing_axial_types', t);
end
end

function w = orderWarning(pick, c, row, r, type, L, rel, fast)
% The warning on a bearing that is not on the shelf: the aircraft bearing to order, or the
% size to ask the maker for, with what the order has to say. c is its candidate, row its row,
% r its duty, L its loads, rel the reliability [%]; fast is false when some standard bearing of
% the bore would stand the speed, so that the load asks for this one.
size_ = {gbd.ui.fmt(row.d, 'tr'), gbd.ui.fmt(row.D, 'tr'), gbd.ui.fmt(row.B, 'tr')
    gbd.ui.fmt(row.d, 'en'), gbd.ui.fmt(row.D, 'en'), gbd.ui.fmt(row.B, 'en')};
size_ = {strjoin(size_(1, :), ' × '), strjoin(size_(2, :), ' × ')};
if strcmp(pick.result, 'order')
    msg = say('bearing_order_why_load');
    action = say('bearing_order_action', pick.designation, cageName(c.speed));
    if fast
        msg = say('bearing_order_why_speed', short(c.n_need));
    end
    if fast || c.speed.DN > 1e6         % oil jets above it: Timken, page 51
        action = joined(action, say('bearing_order_jet'));
    end
    if pick.sure
        msg = joined(msg, say('bearing_order_msg', pick.designation, size_));
    else
        msg = joined(msg, say('bearing_order_open_msg', pick.designation, size_));
        action = joined(action, say('bearing_order_confirm', advised(r.P_eq, 'up'), short(L.n), short(c.n_need), ...
            short(min(L.nu)), rel, L.L10req));
    end
    % the maker's advice on the ratio of rating and load (Timken, page 46)
    ratio = row.C / r.P_eq;
    if ratio > 10
        action = joined(action, say('bearing_order_light', short(ratio, 10)));
    elseif ratio < 3
        action = joined(action, say('bearing_order_heavy', short(ratio, 3)));
    end
else
    msg = say('bearing_ask_msg', short(c.n_need), pick.designation, size_);
    action = say('bearing_ask_action', row.d, advised(r.C_req, 'up'), advised(r.C0_req, 'up'), ...
        advised(c.n_need, 'up'), cageName(c.speed));
    if strcmp(type, 'four_point')
        action = joined(action, say('bearing_ask_split', advised(max([L.spectrum(L.spectrum(:, 1) > 0, 3); L.Fa0]), 'up')));
    end
end
w = gbd.calc.warn(['bearing_' pick.result], 'n_rpm', 'warning', msg, joined(action, special(c.speed)));
end

function t = special(s)
% What to add above 2 million mm·rpm, {tr, en}; '' below it.
t = {'', ''};
if s.special
    t = say('bearing_order_special');
end
end

function t = cageName(s)
% The cage of a speed s in words, {tr, en}.
t = say(['bearing_cage_' s.cage]);
end

function w = noFit(cands, nearest, T, in, L, label, req, F)
% The warning that no bearing fits: the nearest candidate and what it fails, on the field
% of its worst criterion; without a bearing of the bore, the bores
% of the catalogue next to it. The action leads with the change of the bearing: the first
% larger bore at which one is enough for this duty (tried here, req that of
% gbd.calc.bearing.select), or that none of them is.
% Without a bearing of the bore, the action names the bores of the type's catalogue (read
% from it, so it follows the catalogue) and never a bore below the shaft's: the first above it
% at which a bearing is enough (without one the smallest above it), or, above the largest,
% that no catalogue bearing fits the shaft.
bores = unique(T.d(T.type == string(in.brg_type)));
if isempty(nearest)
    [upper, enough] = firstFit(L, req, T, F, bores(bores > in.d_mm));
    msg = say('bearing_no_fit_bore_msg', in.d_mm);
    if ~any(bores > in.d_mm)
        action = say('bearing_no_fit_bore_none_action', min(bores), max(bores), in.d_mm);
    elseif isempty(upper)
        action = say('bearing_no_fit_bore_action', label.d_mm, min(bores), max(bores), in.d_mm, min(bores(bores > in.d_mm)));
    else
        action = joined(say('bearing_no_fit_bore_action', label.d_mm, min(bores), max(bores), in.d_mm, upper), ...
            say('bearing_no_fit_bore_enough', enough));
    end
    w = gbd.calc.warn('bearing_no_fit', 'd_mm', 'warning', msg, action);
    return
end
c = cands(nearest);
t = gbd.calc.bearing.rowOf(c.designation);
life = c.life;
D = 0;
B = 0;
if ~isempty(in.Dmax_mm)
    D = t.D / in.Dmax_mm;
end
if ~isempty(in.Bmax_mm)
    B = t.B / in.Bmax_mm;
end
ratio = struct('envelope', max(D, B), 'axial', c.axial.ratio, 'life', L.L10req / life, 'static', L.s0min / c.s0, ...
    'speed', c.speed.DN / c.speed.DN_best);
[~, k] = max(cellfun(@(x) ratio.(x), c.reasons));
msg = say('bearing_no_fit_msg', c.designation, reasonText(c, t, in, L));
% a weak bearing: first a bigger bearing or another type
bigger = say('bearing_no_fit_other');
if any(strcmp(c.reasons{k}, {'axial', 'life', 'static'}))
    [upper, enough] = firstFit(L, req, T, F, bores(bores > in.d_mm));
    if ~isempty(upper)
        bigger = say('bearing_no_fit_bigger', label.d_mm, upper, enough);
    end
end
switch c.reasons{k}
    case 'axial'
        field = c.axial.field;
        action = joined(bigger, carriers(in.brg_type, L));
    case 'speed'
        field = 'n_rpm';
        action = speedAction(c.speed, in, label);
    case 'life'
        field = 'L10req_h';
        action = joined(bigger, say('bearing_no_fit_two'));
        if life >= 0.1 * L.L10req       % a far shorter life is no way out
            action = joined(action, say('bearing_no_fit_life_action', label.L10req_h, advised(life, 'down')));
        end
    case 'static'
        field = 's0min';
        action = joined(bigger, say('bearing_no_fit_two'));
        if c.s0 >= 1                    % a lower safety is none
            action = joined(action, say('bearing_no_fit_static_action', label.s0min, advised(c.s0, 'down')));
        end
    otherwise
        field = 'Dmax_mm';
        size_ = t.D;
        if B > D
            field = 'Bmax_mm';
            size_ = t.B;
        end
        action = say('bearing_no_fit_envelope_action', label.(field), size_);
        if D > 1 && B > 1               % one of the two alone is not enough
            action = say('bearing_no_fit_envelope_both_action', label.Dmax_mm, t.D, label.Bmax_mm, t.B);
        end
end
w = gbd.calc.warn('bearing_no_fit', field, 'warning', msg, action);
end

function [d, name] = firstFit(L, req, T, F, bores)
% The first of the bores at which a bearing is found for the duty and its name with how it
% is got or what is open, {tr, en}; [] without one. The loads stay those of the bore asked for.
d = [];
name = {'', ''};
for bore = reshape(bores, 1, [])
    req.d = bore;
    [~, ~, p] = gbd.calc.bearing.select(L, req, T(T.d == bore, :), F);
    if ~strcmp(p.result, 'none')
        d = bore;
        key = p.result;
        if strcmp(key, 'order') && ~p.sure
            key = 'confirm';
        end
        name = say(['bearing_no_fit_as_' key], p.designation);
        return
    end
end
end

function action = speedAction(s, in, label)
% The advice on a speed s above the limit of every cage or of the design: the speed that
% meets both limits, or a smaller bore.
DN = s.DN_best;
if isscalar(in.DNmax) && in.DNmax > 0   % the check mode judges the speed without it too
    DN = min(DN, in.DNmax);
end
action = say('bearing_no_fit_speed_action', label.n_rpm, advised(DN / (in.d_mm * in.kos), 'down'), ...
    label.d_mm, advised(DN / (in.n_rpm * in.kos), 'down'));
end

function t = joined(a, b)
% The two texts a and b ({tr, en}) one after the other, in each language.
t = strtrim({[a{1} ' ' b{1}], [a{2} ' ' b{2}]});
end

function why = inputReason(bad, ids, label)
% The reason, {tr, en}, of a check that needs the inputs ids while those of them in bad
% are invalid, naming their labels; {} when none of them is.
names = unique(bad(ismember(bad, ids)), 'stable');
why = {};
if isempty(names)
    return
end
tr = cellfun(@(id) label.(id){1}, names, 'UniformOutput', false);
en = cellfun(@(id) label.(id){2}, names, 'UniformOutput', false);
why = say('bearing_reason_inputs', {strjoin(tr, ', '), strjoin(en, ', ')});
end

function why = firstGiven(first, fallback)
% first when it is given, otherwise fallback.
why = first;
if isempty(why)
    why = fallback;
end
end

% ---------------------------------------------------------------- values

function x = valueOf(in, id, bad)
% The number of input id; NaN when it is invalid, empty or missing.
x = NaN;
if ~any(strcmp(bad, id)) && isfield(in, id) && ~isempty(in.(id))
    x = double(in.(id));
end
end

function ec = ecOf(F, cls, Dpw)
% e_C: the lower value of the cleanliness class cls for the pitch diameter Dpw, below
% 100 mm or from 100 mm (gbd.std.iso281.contamination); NaN for no class or no diameter.
ec = NaN;
row = F.ec(F.ec.class == string(cls), :);
if height(row) ~= 1 || isnan(Dpw)
    return
end
ec = row.ec_small_lo;
if Dpw >= 100
    ec = row.ec_large_lo;
end
end

function T = waltherT(nu40, nu100, nu)
% The temperature [°C] at which the oil of gbd.calc.shared.walther has the viscosity
% nu: the same two-point fit of ASTM D341 solved for T.
Y = @(x) log10(log10(x + 0.7));
X = @(t) log10(t + 273.15);
B = (Y(nu40) - Y(nu100)) / (X(100) - X(40));
A = Y(nu40) + B * X(40);
T = 10^((A - Y(nu)) / B) - 273.15;
end

function s = srcOf(url, date)
% A source: the page and the date it was read.
s = sprintf('%s (%s)', char(url), char(date));
end

function t = failing(checks)
% What fails, {tr, en}: the short names of the checks that are not met, for the summary.
ids = {checks(strcmp({checks.state}, 'finding')).id};
names = cellfun(@(id) say(['bearing_bad_' id]), ids, 'UniformOutput', false);
names = vertcat(names{:});
t = {strjoin(names(:, 1), ', '), strjoin(names(:, 2), ', ')};
end

function t = say(key, varargin)
% The dictionary text key in both languages with its arguments (gbd.calc.shared.say).
t = gbd.calc.shared.say(key, varargin{:});
end

function t = short(varargin)
% A computed value of a sentence, {tr, en} (gbd.calc.shared.short).
t = gbd.calc.shared.short(varargin{:});
end

function t = advised(x, way)
% A number of an advice, {tr, en}, rounded to the safe side (gbd.calc.shared.advised).
t = gbd.calc.shared.advised(x, way);
end
