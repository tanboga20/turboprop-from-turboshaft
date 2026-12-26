function out = compute(in)
%COMPUTE The tolerance stack calculator: worst case, root sum square and Monte Carlo.
%   out = gbd.calc.stack.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.stack.spec. The template gives
%   the chain (gbd.calc.stack.templates; 'custom' the user's table) and
%   gbd.calc.stack.chain its result; only the inputs of the chosen template are checked.
%
%   Checks: lower (the smallest result at least lo_mm; empty: 0, a gap does not close) and,
%   when hi_mm is given, upper (the largest result at most hi_mm), both by the criterion
%   chosen: the worst case or the RSS limits. An input at fault leaves them not evaluated.
%   The warning of a finding (stack_low, stack_high) sits on the field that moves the
%   result and gives its value; where the band is wider than the range asked for, on the
%   tolerance with the largest share; where the field cannot reach that value, on the
%   limit asked for. With the RSS criterion a uniform contributor gives stack_rss_uniform:
%   the RSS limits take every contributor as normal. An internal pair whose tips clash by
%   the check of the gear pair tool (trochoid2 of gbd.calc.gearpair.compute not passed) is
%   noted (stack_tip_clash): the chain of the backlash does not see it.
%   The headline is the smallest result by the criterion [mm], for the shim the number of
%   thicknesses to keep. The summary gives the results of both methods and says whether the
%   one chosen stays within the limits wanted. Every text comes from data/strings/stack.csv.

S = gbd.calc.stack.spec();
label = struct();
def = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
    def.(d.id) = d;
end

% ---------------------------------------------------------------- inputs of the template
[warnings, bad] = gbd.calc.shared.checkInputs(in, S, ...
    {'stack_template', 'stack_criterion', 'lo_mm', 'hi_mm', 'nMC'});
kind = 'custom';
kindOk = ~any(strcmp(bad, 'stack_template'));
if kindOk
    kind = char(in.stack_template);
end
rss = ~any(strcmp(bad, 'stack_criterion')) && strcmp(char(in.stack_criterion), 'rss');
TEMP = {'TH_C', 'TG_C', 'alphaH', 'alphaG'};
AXIAL = {'LH_mm', 'tLH_mm', 'LS_mm', 'tLS_mm', 'B_mm', 'tB_mm'};
switch kind
    case 'backlash'
        ids = [{'pair_type', 'z1', 'z2', 'mn_mm', 'alphan_deg', 'beta_deg', 'x1', 'x2', 'Esns1_um', ...
            'Tsn1_um', 'Esns2_um', 'Tsn2_um', 'Aa_um', 'Fr1_um', 'Fr2_um'}, TEMP];
    case 'axial'
        ids = [AXIAL, TEMP];
    case 'shim'
        ids = [AXIAL, {'gset_mm', 'step_mm'}];
    otherwise
        ids = {};
end
[w, more] = gbd.calc.shared.checkInputs(in, S, ids);
warnings = [warnings, w];
bad = [bad, more];
if kindOk && strcmp(kind, 'custom')
    % the shared check takes neither blank rows nor negative cells, which a chain has
    w = tableWarning(in.chain, label.chain);
    warnings = [warnings, w];
    if ~isempty(w)
        bad{end + 1} = 'chain';
    end
end
lo = 0;
hi = [];
if any(strcmp(bad, 'lo_mm'))
    lo = NaN;
elseif ~isempty(in.lo_mm)
    lo = in.lo_mm;
end
if any(strcmp(bad, 'hi_mm'))
    hi = NaN;
elseif ~isempty(in.hi_mm)
    hi = in.hi_mm;
    if hi < lo
        warnings(end + 1) = gbd.calc.warn('stack_window', 'hi_mm', 'warning', ...
            say('stack_window_msg', hi, lo), say('stack_window_action', label.hi_mm, lo, label.lo_mm));
        bad{end + 1} = 'hi_mm';
    end
end

% ---------------------------------------------------------------- the chain
T = [];
info = struct();
if isempty(bad)
    switch kind
        case 'backlash'
            internal = strcmp(char(in.pair_type), 'internal');
            if internal && in.z2 <= in.z1
                warnings(end + 1) = gbd.calc.warn('stack_internal_teeth', 'z2', 'error', ...
                    say('stack_internal_teeth_msg'), say('stack_internal_teeth_action', label.z2, in.z1 + 1));
                bad{end + 1} = 'z2';
            else
                g = struct('z1', in.z1, 'z2', in.z2, 'mn', in.mn_mm, 'alpha_n', in.alphan_deg, ...
                    'beta', in.beta_deg, 'x1', in.x1, 'x2', in.x2, 'internal', internal, ...
                    'Es1', in.Esns1_um, 'Ts1', in.Tsn1_um, 'Es2', in.Esns2_um, 'Ts2', in.Tsn2_um, ...
                    'Aa', in.Aa_um, 'Fr1', in.Fr1_um, 'Fr2', in.Fr2_um, 'TH', in.TH_C, 'TG', in.TG_C, ...
                    'alphaH', in.alphaH, 'alphaG', in.alphaG);
                [T, info] = gbd.calc.stack.templates('backlash', g);
                if ~isfinite(info.aw)
                    % no working pressure angle unless x2 +- x1 exceeds
                    % -(z2 +- z1) inv(alpha_t)/(2 tan(alpha_n))
                    s = 1 - 2 * internal;
                    at = atan(tand(in.alphan_deg) / cosd(in.beta_deg));
                    least = -(in.z2 + s * in.z1) * (tan(at) - at) / (2 * tand(in.alphan_deg)) - s * in.x1;
                    warnings(end + 1) = gbd.calc.warn('stack_shift', 'x2', 'error', say('stack_shift_msg'), ...
                        say('stack_shift_action', label.x2, rounded(least, 'up')));
                    bad{end + 1} = 'x2';
                elseif internal && tipsClash(in)
                    warnings(end + 1) = gbd.calc.warn('stack_tip_clash', 'z2', 'info', ...
                        say('stack_tip_clash_msg', in.z1, in.z2), say('stack_tip_clash_action', label.z2));
                end
            end
        case {'axial', 'shim'}
            g = struct('LH', in.LH_mm, 'tLH', in.tLH_mm, 'LS', in.LS_mm, 'tLS', in.tLS_mm, 'B', in.B_mm, ...
                'tB', in.tB_mm, 'gset', in.gset_mm, 'step', in.step_mm, 'TH', in.TH_C, 'TG', in.TG_C, ...
                'alphaH', in.alphaH, 'alphaG', in.alphaG);
            [T, info] = gbd.calc.stack.templates(kind, g);
        otherwise
            T = gbd.calc.stack.templates('custom', in.chain);
    end
end
ok = isempty(bad);

% ---------------------------------------------------------------- rows and checks
rows = gbd.calc.row();
R = [NaN NaN];
why = {};
byName = say('stack_by_worst');
if rss
    byName = say('stack_by_rss');
end
if ok
    C = gbd.calc.stack.chain(T, struct('lo', lo, 'hi', hi, 'nMC', in.nMC));
    R = C.wc;
    if rss
        R = C.rss;
    end
    % a result at its limit but for the binary error of the sum is at its limit
    if abs(R(1) - lo) <= 1e-9
        R(1) = lo;
    end
    if ~isempty(hi) && abs(R(2) - hi) <= 1e-9
        R(2) = hi;
    end
    rows = resultRows(kind, T, C, info);
else
    why = inputReason(bad, label, in);
end
checks = gbd.calc.check();
checks(end + 1) = gbd.calc.shared.limitCheck('lower', say('stack_check_lower', byName), R(1), lo, 'mm', 'min', why);
if ~isempty(hi)
    checks(end + 1) = gbd.calc.shared.limitCheck('upper', say('stack_check_upper', byName), R(2), hi, 'mm', 'max', why);
end

% ---------------------------------------------------------------- warnings on the result
if strcmp(checks(1).state, 'finding')
    [field, action] = advice(kind, in, def, label, T, C, R, [lo, hi], lo - R(1));
    warnings(end + 1) = gbd.calc.warn('stack_low', field, 'warning', ...
        say('stack_low_msg', short(R(1), lo), lo, byName), action);
end
if numel(checks) > 1 && strcmp(checks(2).state, 'finding')
    [field, action] = advice(kind, in, def, label, T, C, R, [lo, hi], hi - R(2));
    warnings(end + 1) = gbd.calc.warn('stack_high', field, 'warning', ...
        say('stack_high_msg', short(R(2), hi), hi, byName), action);
end
if ok && rss && any(strcmp(T.dist, 'uniform'))
    warnings(end + 1) = gbd.calc.warn('stack_rss_uniform', 'stack_criterion', 'warning', ...
        say('stack_rss_uniform_msg', short(C.mc.p00135), short(C.mc.p99865)), ...
        say('stack_rss_uniform_action', label.stack_criterion, short(C.mc.ppm)));
end

% ---------------------------------------------------------------- headline, summary, drawings
result = say(['stack_result_' kind]);
if strcmp(kind, 'shim')
    n = NaN;
    if ok
        n = info.n;
    end
    out.headline = gbd.calc.shared.headline(say('stack_headline_shim'), n, '–', checks);
else
    out.headline = gbd.calc.shared.headline(say(['stack_headline_' kind], byName), R(1), 'mm', checks);
end
if ~ok
    t = say('stack_summary_none', why);
elseif strcmp(kind, 'shim')
    t = say('stack_summary_shim', info.n, short(info.tmin), short(info.tmax), in.step_mm, verdictOf(checks, kind, in, rss));
else
    t = say('stack_summary', result, short(C.wc(1), lo), short(C.wc(2), hi), short(C.rss(1), lo), ...
        short(C.rss(2), hi), verdictOf(checks, kind, in, rss));
end
t = strtrim(t);
out.summary_tr = t{1};
out.summary_en = t{2};
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = {};
out.zero_load = false;              % a chain has no load
if ok
    names = cellfun(@(n) capital(partLabel(n)), T.name, 'UniformOutput', false);
    out.figures = {@(ax, lang) drawStack(ax, lang, C, lo, hi, result), ...
        @(ax, lang) drawShares(ax, lang, C.share, names)};
end
end

% ---------------------------------------------------------------- helpers

function tf = tipsClash(in)
% Whether the tips of the internal pair clash as the gear pair tool finds it with its
% standard tip diameters: the check trochoid2 fails, or the ring's tip lies inside its base
% circle or inside the pinion's tip circle, where that check has no value.
v = gbd.calc.defaults(gbd.calc.gearpair.spec());
for f = {'pair_type', 'z1', 'z2', 'mn_mm', 'alphan_deg', 'beta_deg', 'x1', 'x2'}
    v.(f{1}) = in.(f{1});
end
c = gbd.calc.gearpair.compute(v).checks;
tf = ~strcmp(c(strcmp({c.id}, 'trochoid2')).state, 'pass');
end

function [field, action] = advice(kind, in, def, label, T, C, R, asked, delta)
% The field and the action that move the result R of the chain T by delta [mm] (up when
% positive) into the range asked for ([lo] or [lo, hi]).
if numel(asked) > 1 && R(2) - R(1) > asked(2) - asked(1)
    [share, k] = max(C.share);
    fields = struct('Esn1', 'Tsn1_um', 'Esn2', 'Tsn2_um', 'a', 'Aa_um', 'Fr1', 'Fr1_um', 'Fr2', 'Fr2_um', ...
        'LH', 'tLH_mm', 'LS', 'tLS_mm', 'B1', 'tB_mm', 'B2', 'tB_mm');
    field = 'chain';
    if isfield(fields, T.name{k})
        field = fields.(T.name{k});
    end
    action = say('stack_action_narrow', short(R(2) - R(1), asked(2) - asked(1)), asked(2) - asked(1), ...
        partLabel(T.name{k}), short(100 * share));
    return
end
raise = delta > 0;
switch kind
    case 'custom'
        field = 'chain';
        action = say('stack_action_custom_down', rounded(-delta, 'up'));
        if raise
            action = say('stack_action_custom_up', rounded(delta, 'up'));
        end
        return
    case 'backlash'                 % thinner teeth open the backlash
        field = 'Esns2_um';
        target = in.Esns2_um - 1000 * delta / cosd(in.alphan_deg);
        raise = ~raise;
    otherwise
        field = 'LH_mm';
        grow = 1;
        if strcmp(kind, 'axial')
            grow = 1 + in.alphaH * (in.TH_C - 20);
        end
        target = in.LH_mm + delta / grow;
end
ways = {'down', 'up'};
way = ways{1 + raise};
bound = rounded(target, way);
if strcmp(kind, 'backlash')                % whole micrometres
    x = gbd.calc.shared.roundBound(target, way);
    if x >= def.(field).lo && x <= def.(field).hi
        bound = x;
    end
end
if target >= def.(field).lo && target <= def.(field).hi
    action = say(['stack_action_' way], label.(field), bound, def.(field).unit, say(['stack_why_' kind '_' way]));
elseif delta > 0
    field = 'lo_mm';
    action = say('stack_action_relax_low', label.lo_mm, gbd.calc.shared.roundBound(R(1), 'down'));
else
    field = 'hi_mm';
    action = say('stack_action_relax_high', label.hi_mm, gbd.calc.shared.roundBound(R(2), 'up'));
end
end

function w = tableWarning(t, label)
% The warning of a chain table that cannot be computed (the empty list when it can): no
% filled row, a row with a blank or wrong cell, or an upper deviation below the lower
% one; the first row at fault is named.
w = gbd.calc.warn();
cols = {'nominal', 'upper', 'lower', 'coef', 'dist'};
v = NaN(0, 5);
if istable(t) && all(ismember(cols, t.Properties.VariableNames)) && ...
        all(varfun(@isnumeric, t(:, cols), 'OutputFormat', 'uniform'))
    v = t{:, cols};
end
used = find(~all(isnan(v), 2));
if isempty(used)
    w = gbd.calc.warn('stack_table_empty', 'chain', 'warning', say('stack_table_empty_msg'), ...
        say('stack_table_empty_action', label));
    return
end
for k = reshape(used, 1, [])
    if ~all(isfinite(v(k, :))) || ~any(v(k, 5) == [1 2])
        w = gbd.calc.warn('stack_table_cell', 'chain', 'warning', say('stack_table_cell_msg', k), ...
            say('stack_table_cell_action', k));
        return
    elseif v(k, 2) < v(k, 3)
        w = gbd.calc.warn('stack_table_order', 'chain', 'warning', ...
            say('stack_table_order_msg', k, v(k, 2), v(k, 3)), say('stack_table_order_action', k, v(k, 3), v(k, 2)));
        return
    end
end
end

function rows = resultRows(kind, T, C, info)
% The result rows: the values of the template, the three methods, the shares.
NIST = 'NISTIR 6223 (1998), 4.1';
symbol = struct('backlash', 'j_{bn}', 'axial', 'g', 'shim', 's', 'custom', 'R');
s = symbol.(kind);
list = cell(0, 5);                      % id, symbol, value, unit, source
if strcmp(kind, 'backlash')
    list = {'aw', 'a_w', info.aw, 'mm', 'ISO 21771-1:2024, (65), (66)'
        'kj', 'k_j', info.kj, '–', 'Dengel, KHK-USA, Gear Solutions'};
end
if isfield(info, 'thermal')
    list(end + 1, :) = {'thermal', ['\Delta ' s], info.thermal, 'mm', 'Wikipedia, ISO 1 (20 °C)'};
end
if strcmp(kind, 'shim')
    list = {'shim_min', 's_{min}', info.tmin, 'mm', NIST
        'shim_max', 's_{max}', info.tmax, 'mm', NIST
        'shim_n', 'n_s', info.n, '–', NIST};
end
list = [list; {
    'nominal', s, C.nominal, 'mm', NIST
    'mean', '\mu', C.mean, 'mm', NIST
    'wc_min', 'R_{WC,min}', C.wc(1), 'mm', NIST
    'wc_max', 'R_{WC,max}', C.wc(2), 'mm', NIST
    'rss_min', 'R_{RSS,min}', C.rss(1), 'mm', NIST
    'rss_max', 'R_{RSS,max}', C.rss(2), 'mm', NIST
    'mc_mean', '\mu_{MC}', C.mc.mean, 'mm', NIST
    'mc_std', '\sigma_{MC}', C.mc.std, 'mm', NIST
    'mc_p00135', 'P_{0.135}', C.mc.p00135, 'mm', NIST
    'mc_p99865', 'P_{99.865}', C.mc.p99865, 'mm', NIST
    'mc_ppm', 'n_{out}', C.mc.ppm, 'ppm', NIST}];
rows = gbd.calc.row();
for k = 1:size(list, 1)
    [id, sym, value, unit, source] = list{k, :};
    rows(end + 1) = gbd.calc.row(id, say(['stack_row_' id]), sym, value, unit, say(['stack_m_' id]), source); %#ok<AGROW>
end
for k = 1:height(T)
    if T.upper(k) > T.lower(k)
        rows(end + 1) = gbd.calc.row(['share_' T.name{k}], say('stack_row_share', partLabel(T.name{k})), ...
            sprintf('p_{%d}', k), 100 * C.share(k), '%', say('stack_m_share'), NIST); %#ok<AGROW>
    end
end
end

function t = partLabel(name)
% The name of a contributor in both languages; row<k> of the user's table by its number.
if startsWith(name, 'row')
    t = say('stack_part_row', name(4:end));
else
    t = say(['stack_part_' name]);
end
end

function t = verdictOf(checks, kind, in, rss)
% Whether the result stays within the limits wanted, {tr, en}: the first limit it misses.
% Without a limit entered only a gap that does not close is worth a word.
c = checks(find(strcmp({checks.state}, 'finding'), 1));
if ~isempty(c)
    t = say(['stack_verdict_' c.id], c.limit);
elseif ~isempty(in.lo_mm) || ~isempty(in.hi_mm)
    t = say('stack_verdict_good');
elseif any(strcmp(kind, {'backlash', 'axial'}))
    how = {'worst', 'rss'};
    t = say(['stack_verdict_gap_' how{1 + rss}]);
else
    t = {'', ''};
end
end

function t = short(varargin)
% A calculated value for a sentence (gbd.calc.shared.short).
t = gbd.calc.shared.short(varargin{:});
end

function t = capital(t)
% The text {tr, en} with a capital at its start.
t = {gbd.ui.upperFirst(t{1}, 'tr'), gbd.ui.upperFirst(t{2}, 'en')};
end

function why = inputReason(bad, label, in)
% The reason {tr, en} that names the inputs at fault. Tolerances that nobody entered are no mistake: the
% reason then says who chooses them with the reader.
tr = cellfun(@(id) label.(id){1}, bad, 'UniformOutput', false);
en = cellfun(@(id) label.(id){2}, bad, 'UniformOutput', false);
key = 'stack_reason_inputs';
if all(cellfun(@(id) endsWith(id, '_um') && isnumeric(in.(id)) && all(isnan(in.(id)(:))), bad))
    key = 'stack_reason_blank';
end
why = say(key, {strjoin(tr, ', '), strjoin(en, ', ')});
end

function t = rounded(x, direction)
% x in the number format of each language, rounded the safe way.
t = {gbd.ui.fmt(x, 'tr', 'Round', direction), gbd.ui.fmt(x, 'en', 'Round', direction)};
end

function t = say(key, varargin)
% A dictionary text in both languages ({tr, en}), filled (gbd.calc.shared.say).
t = gbd.calc.shared.say(key, varargin{:});
end
