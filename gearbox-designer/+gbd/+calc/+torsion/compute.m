function out = compute(in)
%COMPUTE The torsional dynamics of a drive train: its natural frequencies against the
%   excitations, a sudden stop of the turbine and a step of its torque.
%   out = gbd.calc.torsion.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.torsion.spec.
%
%   The tables are read by gbd.calc.torsion.readChain; gbd.calc.torsion.modes gives the
%   natural frequencies, stopResponse and stepResponse the torques of the two events.
%   Checks:
%     resonance     the smallest distance of a mode from the band of an excitation over the
%                   steady speed range, as a share of the band's edge, at least margin_pct.
%                   Excitations: once a turn of the propeller, blade passing and twice it,
%                   once and twice a turn of the turbine. Modes above three times the
%                   highest band are listed only (rule of the earlier project)
%     stop_torque   the largest torque in the propeller shaft while the turbine stops
%                   within tstop_s, at most the torque at which it yields, R_e W_p/√3
%     step_factor   the largest torque in any loaded link over its steady torque after the
%                   turbine torque rises to kstep times its value, at most Kover
%   With compare 'simscape' the two events also run in Simscape Driveline (simscapeCompare),
%   which adds rows, a drawing and the checks
%     simscape_difference   how far the largest torques in the propeller shaft by the two
%                   methods, both without damping, are apart, at most ALIKE %
%     stop_backlash the largest torque in the propeller shaft in the stop with backlash, at
%                   most the torque at which it yields
%   A check whose inputs are missing is not evaluated and names them. The warning of a
%   finding gives a value that passes: a stiffness for the one shaft that needs the least
%   change (stiffnessAdvice), a longer stop, a slower or smaller step. Nothing here changes
%   the design. The headline is the smallest distance [%] with margin_pct, its limit. The
%   summary says whether the train stays clear of resonance, which mode is nearest to an
%   excitation, and what the two events do to the propeller shaft and to the link loaded most.
%   Every text comes from data/strings/torsion.csv.

S = gbd.calc.torsion.spec();
label = struct();
def = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
    def.(d.id) = d;
end

% ---------------------------------------------------------------- inputs
ids = {S.inputs(~strcmp({S.inputs.type}, 'table')).id};
second = ~(isfield(in, 'compare') && strcmp(char(in.compare), 'none'));
if ~second
    ids = setdiff(ids, 'backlash_mm', 'stable');    % only the second method uses it
end
[warnings, bad] = gbd.calc.shared.checkInputs(in, S, ids);
if ~any(ismember({'nlo_pct', 'nhi_pct'}, bad)) && in.nlo_pct > in.nhi_pct
    warnings(end + 1) = gbd.calc.warn('torsion_range', 'nhi_pct', 'warning', ...
        say('torsion_range_msg', in.nlo_pct, in.nhi_pct), say('torsion_range_action', label.nhi_pct, in.nlo_pct));
    bad{end + 1} = 'nhi_pct';
end
if ~any(ismember({'dop_mm', 'dip_mm'}, bad)) && in.dip_mm >= in.dop_mm
    warnings(end + 1) = gbd.calc.warn('torsion_bore', 'dip_mm', 'warning', ...
        say('torsion_bore_msg', in.dip_mm, in.dop_mm), say('torsion_bore_action', label.dip_mm, in.dop_mm));
    bad{end + 1} = 'dip_mm';
end
c = gbd.calc.torsion.readChain(tableOf(in, 'rotors'), tableOf(in, 'links'));
warnings = [warnings, c.faults];
bad = [bad, unique({c.faults.field})];
ALIKE = 1;                          % assumption of the app: more is an error of one of the two
TRAIN = {'torsion_engine', 'rotors', 'links'};
need = struct('resonance', {[{'n1_rpm', 'nlo_pct', 'nhi_pct', 'margin_pct', 'blades'}, TRAIN]}, ...
    'stop_torque', {[{'n1_rpm', 'tstop_s', 'zeta', 'dop_mm', 'dip_mm', 'Rey_MPa'}, TRAIN]}, ...
    'step_factor', {[{'T1_Nm', 'kstep', 'tramp_s', 'zeta', 'Kover'}, TRAIN]});
need.simscape_difference = [{'compare', 'n1_rpm', 'T1_Nm', 'tstop_s', 'kstep', 'tramp_s', 'zeta', 'backlash_mm'}, TRAIN];
need.stop_backlash = [need.simscape_difference, {'dop_mm', 'dip_mm', 'Rey_MPa'}];
ready = @(id) ~any(ismember(need.(id), bad));

rows = gbd.calc.row();
figures = {};
names = struct('rotor', {{}}, 'link', {{}});
if ~isempty(c.model)
    names.rotor = cellfun(@(x) word('part', x), c.rotors.name, 'UniformOutput', false);
    names.link = cellfun(@(x) word('link', x), c.links.name, 'UniformOutput', false);
end

% ---------------------------------------------------------------- modes and excitations
OWN = 'turboprop-from-turboshaft';     % the source of a result: the earlier project by its public name
margin = NaN;
marginLimit = NaN;
if ~isempty(c.model)
    m = c.model;
    M = gbd.calc.torsion.modes(m);
    n = numel(M.f);
    i = 1 / abs(m.ratio(end));
    addRow('ratio', 'i', i, '–', say('torsion_m_ratio'), '–');
    near = cell(1, n);
    if ready('resonance')
        marginLimit = in.margin_pct;
        x = excitations(in.n1_rpm, abs(m.ratio(end)), in.blades, [in.nlo_pct, in.nhi_pct] / 100);
        G = 100 * margins(M.f, x);
        judged = isJudged(M.f, x);
        [each, which] = min(G, [], 2);
        margin = min(each(judged));
        for k = 1:n
            near{k} = say('torsion_m_mode_far');
            if judged(k) && each(k) < 0
                near{k} = say('torsion_m_mode_inside', x(which(k)).name, about(-each(k)));
            elseif judged(k)
                near{k} = say('torsion_m_mode_near', x(which(k)).name, about(each(k)));
            end
        end
    end
    for k = 1:n
        t = say('torsion_m_mode', names.link{M.main(k)}, about(100 * M.share(k, M.main(k))));
        if ~isempty(near{k})
            t = strcat(t, {' '}, near{k});
        end
        rows(end + 1) = gbd.calc.row(sprintf('mode%d', k), say('torsion_row_mode', k), sprintf('f_{%d}', k), ...
            M.f(k), 'Hz', t, OWN); %#ok<AGROW>
    end
    if ready('resonance')
        for k = 1:numel(x)
            rows(end + 1) = gbd.calc.row(sprintf('excitation%d', k), x(k).name, sprintf('f_{x%d}', k), ...
                x(k).f, 'Hz', say('torsion_m_excitation', x(k).lo, x(k).hi, in.nlo_pct, in.nhi_pct), OWN); %#ok<AGROW>
        end
        figures{end + 1} = @(ax, lang) drawCampbell(ax, lang, M.f, x, ...
            [in.nlo_pct, in.nhi_pct, in.margin_pct], judged & each < in.margin_pct);
    end
    if ~any(strcmp(bad, 'n1_rpm'))
        meshRows();
    end
    figures{end + 1} = @(ax, lang) drawModes(ax, lang, M, m, c.links, names.rotor);
end

% ---------------------------------------------------------------- the sudden stop
stopPeak = NaN;
yield = NaN;
if ready('stop_torque')
    w0 = in.n1_rpm * pi / 30;
    stop = gbd.calc.torsion.stopResponse(m, w0, in.tstop_s, in.zeta);
    stopPeak = stop.peak(c.prop);
    yield = in.Rey_MPa / sqrt(3) * pi * (in.dop_mm^4 - in.dip_mm^4) / (16 * in.dop_mm) / 1000;
    addRow('stop_peak', 'T_{stop}', stopPeak, 'N·m', say('torsion_m_stop_peak', in.tstop_s), OWN);
    addRow('stop_qs', 'T_{qs}', stop.qs(c.prop), 'N·m', say('torsion_m_stop_qs'), OWN);
    addRow('stop_daf', 'D_{stop}', stop.daf(c.prop), '–', say('torsion_m_daf'), OWN);
    addRow('yield', 'T_{y}', yield, 'N·m', say('torsion_m_yield'), OWN);
    late = in.tstop_s + 8 / stop.f1;    % the rest only dies away
    calm = [0 0, in.tstop_s([1 1]), late; stop.qs(c.prop) * [0 1 1 0 0]];
    figures{end + 1} = @(ax, lang) drawTorque(ax, lang, 'stop', stop.t, -stop.T(c.prop, :), calm, NaN);
end

% ---------------------------------------------------------------- the torque step
stepRatio = NaN;
stepLimit = NaN;
if ready('step_factor')
    stepLimit = in.Kover;
    step = gbd.calc.torsion.stepResponse(m, in.T1_Nm, in.kstep, in.tramp_s, in.zeta);
    [stepRatio, worst] = largestRatio(step);
    from = '–';                         % a method of the app
    addRow('step_start', 'T_{0}', step.start(c.prop), 'N·m', say('torsion_m_step_start'), from);
    addRow('step_peak', 'T_{step}', step.peak(c.prop), 'N·m', say('torsion_m_step_peak', in.kstep, in.tramp_s), from);
    addRow('step_daf', 'D_{step}', step.daf(c.prop), '–', say('torsion_m_daf'), from);
    addRow('step_ratio', 'T_{max}/T_{0}', stepRatio, '–', say('torsion_m_step_ratio', names.link{worst}), from);
    if ready('stop_torque')
        loaded = abs(step.start) > 1e-6 * max(abs(step.start)) & ~strcmp(c.links.kind, 'shaft');
        if any(loaded)
            r = stop.peak ./ abs(step.start);
            r(~loaded) = -Inf;
            [r, k] = max(r);
            addRow('stop_mesh', 'T_{stop}/T_{0}', r, '–', say('torsion_m_stop_mesh', names.link{k}), OWN);
        end
    end
    calm = [0, in.tramp_s, in.tramp_s + 8 / M.f(1); step.start(c.prop), step.final(c.prop([1 1]))'];
    figures{end + 1} = @(ax, lang) drawTorque(ax, lang, 'step', step.t, step.T(c.prop, :), calm, ...
        in.Kover * step.start(c.prop));
end

% ---------------------------------------------------------------- the second method
sim = struct('ok', false, 'reason', {{}});
if second && ready('simscape_difference')
    sim = simscapeCompare(m, c.links, c.prop, in);
end
if sim.ok
    secondRows();
end

% ---------------------------------------------------------------- checks and warnings
checks = gbd.calc.check();
checks(end + 1) = checkOf('resonance', margin, marginLimit, '%', 'min');
checks(end + 1) = checkOf('stop_torque', stopPeak, yield, 'N·m', 'max');
checks(end + 1) = checkOf('step_factor', stepRatio, stepLimit, '–', 'max');
if second
    [apart, gapPeak] = deal(NaN);
    if sim.ok
        apart = max(sim.stop.diff, sim.step.diff);
        gapPeak = sim.stop.gap;
    end
    checks(end + 1) = checkOf('simscape_difference', apart, ALIKE, '%', 'max', sim.reason);
    checks(end + 1) = checkOf('stop_backlash', gapPeak, yield, 'N·m', 'max', sim.reason);
end
if strcmp(checks(1).state, 'finding')
    warnings(end + 1) = resonanceWarning();
end
if strcmp(checks(2).state, 'finding')
    warnings(end + 1) = stopWarning();
end
if strcmp(checks(3).state, 'finding')
    warnings(end + 1) = stepWarning();
end
if second && strcmp(checks(4).state, 'finding')
    warnings(end + 1) = gbd.calc.warn('torsion_difference', 'compare', 'warning', ...
        say('torsion_difference_msg', short(apart, ALIKE), ALIKE), say('torsion_difference_action', label.links, label.compare));
end
if second && strcmp(checks(5).state, 'finding')
    warnings(end + 1) = gbd.calc.warn('torsion_backlash', 'tstop_s', 'warning', ...
        say('torsion_backlash_msg', short(gapPeak, yield), in.backlash_mm, short(yield)), ...
        say('torsion_backlash_action', label.tstop_s, in.tstop_s, about((gapPeak / yield)^(1 / 3), 'up')));
end

% ---------------------------------------------------------------- headline and summary
out.headline = gbd.calc.shared.headline(say('torsion_headline'), margin, '%', checks, {'min', marginLimit});
if isempty(c.model)
    first = checks(1);
    t = say('torsion_summary_none', {first.reason_tr, first.reason_en});
else
    if ready('resonance')
        k = find(judged & each == margin, 1);
        nearest = {k, about(M.f(k)), x(which(k)).name, short(abs(margin), in.margin_pct), in.margin_pct};
        if margin < 0
            parts = {say('torsion_summary_inside', nearest{:})};
        elseif margin < in.margin_pct
            parts = {say('torsion_summary_near'), say('torsion_summary_margin', nearest{:})};
        else
            parts = {say('torsion_summary_good'), say('torsion_summary_margin', nearest{:})};
        end
    else
        parts = {say('torsion_summary_unjudged', {checks(1).reason_tr, checks(1).reason_en}), ...
            say('torsion_summary_modes', about(M.f(1)), names.link{M.main(1)})};
    end
    if ready('stop_torque')
        key = 'torsion_summary_stop';
        if stopPeak > yield
            key = 'torsion_summary_stop_yields';
        end
        parts{end + 1} = say(key, short(stopPeak, yield), short(yield));
    end
    if ready('step_factor')
        parts{end + 1} = say('torsion_summary_step', short(stepRatio, in.Kover), in.Kover);
    end
    t = {strjoin(cellfun(@(p) p{1}, parts, 'UniformOutput', false), ' '), ...
        strjoin(cellfun(@(p) p{2}, parts, 'UniformOutput', false), ' ')};
end
out.summary_tr = t{1};
out.summary_en = t{2};
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = figures;
out.zero_load = false;              % the steady torque is at least 0.1 N·m

    function addRow(id, symbol, value, unit, method, source)
        % A result row, kept only when its value is a number.
        if isfinite(value)
            rows(end + 1) = gbd.calc.row(id, say(['torsion_row_' id]), symbol, value, unit, method, source);
        end
    end

    function meshRows()
        % The tooth meshing frequencies at n1: the teeth of gear i times its speed, in a
        % planetary stage relative to the carrier (information only).
        for q = find(c.links.z_i > 0 & ~strcmp(c.links.kind, 'shaft'))'
            speed = abs(m.ratio(c.links.i(q)));
            if strcmp(c.links.kind{q}, 'sun')
                speed = abs(m.ratio(c.links.i(q)) - m.ratio(c.links.carrier(q)));
            elseif strcmp(c.links.kind{q}, 'ring')
                speed = abs(m.ratio(c.links.i(q)) + m.ratio(c.links.carrier(q)));
            end
            rows(end + 1) = gbd.calc.row(sprintf('mesh%d', q), say('torsion_row_mesh', names.link{q}), ...
                sprintf('f_{m%d}', q), c.links.z_i(q) * speed * in.n1_rpm / 60, 'Hz', say('torsion_m_mesh'), ...
                'f = z n/60');
        end
    end

    function secondRows()
        % The rows and the drawing of the second method.
        from = 'Simscape Driveline R2023b';
        for event = {'stop', 'step'}
            e = sim.(event{1});
            addRow(['sim_' event{1}], sprintf('T_{%s,S}', event{1}), e.sim, 'N·m', ...
                say('torsion_m_sim', e.own, about(e.diff), about(e.t_end)), from);
            addRow(['gap_' event{1}], sprintf('T_{%s,j}', event{1}), e.gap, 'N·m', ...
                say('torsion_m_gap', in.backlash_mm, e.calm, in.zeta), from);
            if ~isempty(e.link)
                t = say('torsion_m_gap_mesh_closed', names.link{e.link}, e.calmLink);
                if e.apart > 0
                    t = say('torsion_m_gap_mesh', names.link{e.link}, e.calmLink, about(100 * e.apart));
                end
                addRow(['gap_mesh_' event{1}], sprintf('T_{%s,j}/T_{0}', event{1}), e.gapLink, '–', t, from);
            end
        end
        figures{end + 1} = @(ax, lang) drawBacklash(ax, lang, sim.stop, yield);
    end

    function one = checkOf(id, value, limit, unit, sense, why)
        % The check id, not evaluated with the names of its inputs at fault, else with the
        % reason why.
        reason = inputReason(bad, need.(id), label);
        if isempty(reason) && nargin > 5
            reason = why;
        end
        one = gbd.calc.shared.limitCheck(id, say(['torsion_check_' id]), value, limit, unit, sense, reason);
    end

    function w = resonanceWarning()
        % The mode nearest to an excitation and the one shaft to change.
        q = find(judged & each == margin, 1);
        e = x(which(q));
        key = 'torsion_resonance_msg';
        if margin < 0
            key = 'torsion_resonance_in_msg';
        end
        msg = say(key, q, about(M.f(q)), e.name, about(e.lo), about(e.hi), short(abs(margin), in.margin_pct), ...
            in.margin_pct, names.link{M.main(q)});
        passes = @(f) min(min(100 * margins(f(isJudged(f, x)), x), [], 2)) >= in.margin_pct;
        a = stiffnessAdvice(m, find(strcmp(c.links.kind, 'shaft')), passes);
        if isempty(a.link)
            action = say('torsion_resonance_none_action');
        else
            key = 'torsion_resonance_up_action';
            if a.factor < 1
                key = 'torsion_resonance_down_action';
            end
            way = {'down', 'up'};               % rounded so that the stiffness is reached
            if a.factor < 1
                way = {'up', 'down'};
            end
            action = say(key, label.links, c.linkRow(a.link), names.link{a.link}, about(m.k(a.link)), a.k, ...
                about(1 / a.factor, way{1}), about(a.factor^(1 / 4), way{2}));
        end
        w = gbd.calc.warn('torsion_resonance', 'links', 'warning', msg, action);
    end

    function w = stopWarning()
        % The stop that the propeller shaft bears: at least this long.
        t1 = in.tstop_s;
        peak = stopPeak;
        for tries = 1:20
            if peak <= yield || t1 > def.tstop_s.hi
                break
            end
            t1 = rounded(1.02 * t1 * peak / yield);
            r1 = gbd.calc.torsion.stopResponse(m, w0, t1, in.zeta);
            peak = r1.peak(c.prop);
        end
        thicker = about((stopPeak / yield)^(1 / 3), 'up');
        action = say('torsion_stop_action', label.tstop_s, t1, thicker);
        if peak > yield || t1 > def.tstop_s.hi
            action = say('torsion_stop_shaft_action', thicker);
        end
        w = gbd.calc.warn('torsion_stop', 'tstop_s', 'warning', ...
            say('torsion_stop_msg', short(stopPeak, yield), in.tstop_s, short(yield)), action);
    end

    function w = stepWarning()
        % The rise that stays within the limit: slower, or smaller when a slow one is too
        % large as well.
        ratio = @(factor, ramp) largestRatio(gbd.calc.torsion.stepResponse(m, in.T1_Nm, factor, ramp, in.zeta));
        slow = ratio(in.kstep, def.tramp_s.hi);
        field = 'tramp_s';
        action = {};
        if slow <= in.Kover
            ramp = max(in.tramp_s, 0.1 / M.f(1));
            for tries = 1:60
                ramp = rounded(1.1 * ramp);
                if ramp > def.tramp_s.hi
                    break
                end
                if ratio(in.kstep, ramp) <= in.Kover
                    action = say('torsion_step_ramp_action', label.tramp_s, ramp);
                    break
                end
            end
        end
        if isempty(action)
            field = 'kstep';
            most = 1 + (in.Kover - 1) * (in.kstep - 1) / (stepRatio - 1);
            action = say('torsion_step_factor_action', label.kstep, about(most, 'down'));
        end
        w = gbd.calc.warn('torsion_step', field, 'warning', ...
            say('torsion_step_msg', names.link{worst}, short(stepRatio, in.Kover), in.Kover), action);
    end
end

% ---------------------------------------------------------------- helpers

function tf = isJudged(f, x)
% The modes compared with the excitations: those below three times the highest one, all
% of them when none is.
tf = f < 3 * max([x.hi]);
tf = tf | ~any(tf);
end

function [r, k] = largestRatio(step)
% The largest torque over the steady one of the links that carry a steady torque, and its
% link.
r = step.peak ./ abs(step.start);
r(abs(step.start) <= 1e-6 * max(abs(step.start))) = -Inf;
[r, k] = max(r);
end

function t = tableOf(in, id)
% The table input id, [] when it is missing.
t = [];
if isfield(in, id)
    t = in.(id);
end
end

function why = inputReason(bad, ids, label)
% The reason {tr, en} of a check that needs the inputs ids, naming those at fault; {}
% when none is.
hit = ids(ismember(ids, bad));
why = {};
if ~isempty(hit)
    tr = strjoin(cellfun(@(id) label.(id){1}, hit, 'UniformOutput', false), ', ');
    en = strjoin(cellfun(@(id) label.(id){2}, hit, 'UniformOutput', false), ', ');
    why = say('torsion_reason_inputs', {tr, en});
end
end

function t = word(kind, value)
% The words of a rotor (kind 'part') or a link in both languages; a dash for a blank one.
t = {'—', '—'};
key = ['torsion_' kind '_' value];
if ~isempty(value) && isfield(gbd.ui.str('tr'), key)
    t = say(key);
end
end

function x = rounded(x)
% x to two significant digits, up.
unit = 10^(floor(log10(x)) - 1);
x = ceil(x / unit - 1e-9) * unit;
end

function t = about(x, way)
% x to three significant digits in both languages, rounded the way given.
if nargin < 2
    way = 'nearest';
end
t = {gbd.ui.fmt(x, 'tr', 'Significant', 3, 'Round', way), gbd.ui.fmt(x, 'en', 'Significant', 3, 'Round', way)};
end

function t = short(varargin)
% A value for a sentence, on its side of the limit given (gbd.calc.shared.short).
t = gbd.calc.shared.short(varargin{:});
end

function t = say(key, varargin)
% A dictionary text in both languages ({tr, en}), filled (gbd.calc.shared.say).
t = gbd.calc.shared.say(key, varargin{:});
end
