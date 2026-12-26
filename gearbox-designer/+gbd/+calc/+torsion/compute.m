function out = compute(in)
%COMPUTE The torsional dynamics of a drive train: its natural frequencies against the
%   excitations, a sudden stop of the turbine and a step of its torque.
%   out = gbd.calc.torsion.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.torsion.spec.
%
%   The tables are read by gbd.calc.torsion.readChain; gbd.calc.torsion.modes gives the
%   natural frequencies, stopResponse and stepResponse the torques of the two events.
%   Checks:
%     vibration     the largest share of its fatigue strength that the vibration takes of a shaft or
%                   a mesh in steady running (gbd.calc.torsion.vibration), at most 100 %. When only
%                   the worst case is above, the check is a finding whose text says that the
%                   result is not certain, and out.unsure names it. A mode near an excitation is no
%                   fault by itself: it counts by what it does (CS-E 650(f))
%     resonance     in place of it when no link of the train has a strength or the damping is
%                   zero: the smallest distance of a mode from the band of an excitation over the
%                   steady speed range, as a share of the band's edge, at least margin_pct.
%                   Excitations: once a turn of the propeller, blade passing and twice it,
%                   once and twice a turn of the turbine. Modes above three times the
%                   highest band are listed only (assumption of the app)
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
%   the design. The headline is the value of the first check with its limit. The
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
if ~hasStrength(tableOf(in, 'links'))
    ids = setdiff(ids, {'prop_pct', 'gear_pct'}, 'stable');    % only the vibration of a part with a strength uses them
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
blank = blankOnes(in, bad, c.faults, label);
ALIKE = 1;                          % assumption of the app: more is an error of one of the two
TRAIN = {'torsion_engine', 'rotors', 'links'};
need = struct('resonance', {[{'n1_rpm', 'nlo_pct', 'nhi_pct', 'margin_pct', 'blades'}, TRAIN]}, ...
    'stop_torque', {[{'n1_rpm', 'tstop_s', 'zeta', 'dop_mm', 'dip_mm', 'Rey_MPa'}, TRAIN]}, ...
    'step_factor', {[{'T1_Nm', 'kstep', 'tramp_s', 'zeta', 'Kover'}, TRAIN]});
need.vibration = [{'T1_Nm', 'prop_pct', 'gear_pct', 'zeta'}, need.resonance];
need.simscape_difference = [{'compare', 'n1_rpm', 'T1_Nm', 'tstop_s', 'kstep', 'tramp_s', 'zeta', 'backlash_mm'}, TRAIN];
need.stop_backlash = [need.simscape_difference, {'dop_mm', 'dip_mm', 'Rey_MPa'}];
ready = @(id) ~any(ismember(need.(id), bad));
strong = hasStrength(tableOf(in, 'links')) && (any(strcmp(bad, 'zeta')) || in.zeta > 0);

rows = gbd.calc.row();
figures = {};
names = struct('rotor', {{}}, 'link', {{}});
if ~isempty(c.model)
    names.rotor = cellfun(@(x) word('part', x), c.rotors.name, 'UniformOutput', false);
    names.link = cellfun(@(x) word('link', x), c.links.name, 'UniformOutput', false);
end

% ---------------------------------------------------------------- modes and excitations
OWN = 'GearboxDesigner';     % the source of a result of the app's own method (torsion_sources_k says it in full)
margin = NaN;
marginLimit = NaN;
V = [];                                 % the vibration, best estimate and worst case
unsure = {};                            % checks that fail only in the worst case
if ~isempty(c.model)
    m = c.model;
    M = gbd.calc.torsion.modes(m);
    n = numel(M.f);
    i = 1 / abs(m.ratio(end));
    addRow('ratio', 'i', i, '–', say('torsion_m_ratio'), '–');
    near = cell(1, n);
    if ready('resonance')
        marginLimit = in.margin_pct;
        R = gbd.calc.torsion.resonance(m, in);
        [x, each, which, judged, margin] = deal(R.x, R.each, R.which, R.judged, R.margin);
        for k = 1:n
            near{k} = say('torsion_m_mode_far');
            if judged(k) && each(k) < 0
                near{k} = say('torsion_m_mode_inside', x(which(k)).name, about(-each(k)));
            elseif judged(k)
                near{k} = say('torsion_m_mode_near', x(which(k)).name, about(each(k)));
            end
        end
    end
    if strong && ready('vibration')
        V = gbd.calc.torsion.vibration(m, c.links, in);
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
        shaken = ~strong || isempty(V) || any([V.share] > 100);
        figures{end + 1} = @(ax, lang) drawCampbell(ax, lang, M.f, x, ...
            [in.nlo_pct, in.nhi_pct, in.margin_pct], shaken & judged & each < in.margin_pct);
        addRow('distance', 'p', margin, '%', say('torsion_m_distance'), OWN);
    end
    vibrationRows();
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
if strong
    checks(end + 1) = vibrationCheck();
    top = {say('torsion_headline_vibration'), checks(1).value, '%', checks(1), {'max', 100}};
else
    checks(end + 1) = checkOf('resonance', margin, marginLimit, '%', 'min');
    top = {say('torsion_headline'), margin, '%', checks(1), {'min', marginLimit}};
end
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
top{4} = checks;
out.headline = gbd.calc.shared.headline(top{:});
if isempty(c.model)
    first = checks(1);
    t = say('torsion_summary_none', {first.reason_tr, first.reason_en});
else
    if ~isempty(V)
        parts = {vibrationWords('torsion_summary_vibration')};
    elseif ready('resonance')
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
out.unsure = unsure;                % checks that fail only in the worst case
out.zero_load = false;              % the steady torque is at least 0.1 N·m

    function addRow(id, symbol, value, unit, method, source)
        % A result row, kept only when its value is a number.
        if isfinite(value)
            rows(end + 1) = gbd.calc.row(id, say(['torsion_row_' id]), symbol, value, unit, method, source);
        end
    end

    function vibrationRows()
        % What each shaft and mesh with a strength sees of the vibration.
        for q = find(isfinite(c.links.Ta_Nm) & ~isempty(V))'
            t = say('torsion_m_vib', x(V(1).r.which(q)).name, about(100 * V(1).r.speed(q)), ...
                short(V(2).r.T(q), c.links.Ta_Nm(q)), about(c.links.Ta_Nm(q), 'down'));
            rows(end + 1) = gbd.calc.row(sprintf('vib%d', q), say('torsion_row_vib', names.link{q}), ...
                sprintf('T_{a,%d}', q), V(1).r.T(q), 'N·m', t, 'CS-E 650(f)');
        end
        if ~isempty(V)
            addRow('share', 'u_{a}', V(1).share, '%', say('torsion_m_share'), 'CS-E 650(f)');
            addRow('share_most', 'u_{aw}', V(2).share, '%', say('torsion_m_share_most'), 'CS-E 650(f)');
        end
    end

    function one = vibrationCheck()
        % The best estimate must stay below what the part stands; when only the worst case is
        % above, the result is not certain.
        value = NaN;
        if ~isempty(V)
            value = V(1 + (V(1).share <= 100)).share;
        end
        one = checkOf('vibration', value, 100, '%', 'max');
        if ~isempty(V) && V(1).share <= 100 && V(2).share > 100
            words = vibrationWords('torsion_vibration');
            one = gbd.calc.check('vibration', say('torsion_check_vibration'), 'finding', value, 100, '%', words);
            unsure = {'vibration'};
        end
    end

    function t = vibrationWords(key)
        % The part that the vibration takes most of, in the best estimate and in the worst case.
        w = {'_good', '_unsure', '_over'};
        s = 1 + (V(2).share > 100) + (V(1).share > 100);
        q = V(1 + (s < 3)).link;
        t = say([key w{s}], names.link{q}, short(V(1).share, 100), short(V(2).share, 100));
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
        reason = inputReason(bad, need.(id), label, blank);
        if isempty(reason) && nargin > 5
            reason = why;
        end
        one = gbd.calc.shared.limitCheck(id, say(['torsion_check_' id]), value, limit, unit, sense, reason);
    end

    function w = resonanceWarning()
        % The mode nearest to an excitation and the one shaft to change, for a train whose
        % vibration is judged with what it does.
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
        if ~isempty(V)
            msg = vibrationWords('torsion_vibration');
            if margin >= in.margin_pct      % no mode is near: only a smaller torque or a stronger part helps
                action = say('torsion_vibration_action');
            end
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

function [r, k] = largestRatio(step)
% The largest torque over the steady one of the links that carry a steady torque, and its
% link.
r = step.peak ./ abs(step.start);
r(abs(step.start) <= 1e-6 * max(abs(step.start))) = -Inf;
[r, k] = max(r);
end

function tf = hasStrength(t)
% Whether a link of the table t has an alternating torque it stands.
tf = istable(t) && ismember('Ta_Nm', t.Properties.VariableNames) && any(isfinite(t.Ta_Nm));
end

function t = tableOf(in, id)
% The table input id, [] when it is missing.
t = [];
if isfield(in, id)
    t = in.(id);
end
end

function why = inputReason(bad, ids, label, blank)
% The reason {tr, en} of a check that needs the inputs ids, naming those at fault, then the
% values nobody entered (blank of blankOnes) and who has them; {} when none is.
hit = ids(ismember(ids, bad));
why = {};
if isempty(hit)
    return
end
open = isfield(blank, hit);
if ~all(open)
    tr = strjoin(cellfun(@(id) label.(id){1}, hit(~open), 'UniformOutput', false), ', ');
    en = strjoin(cellfun(@(id) label.(id){2}, hit(~open), 'UniformOutput', false), ', ');
    why = say('torsion_reason_inputs', {tr, en});
end
if any(open)
    names = cellfun(@(id) blank.(id), hit(open), 'UniformOutput', false);
    names = [names{:}];
    ask = say('torsion_reason_blank', {strjoin(names(1, :), ', '), strjoin(names(2, :), ', ')});
    if isempty(why)
        why = ask;
    else
        why = strcat(why, {' '}, ask);
    end
end
end

function blank = blankOnes(in, bad, faults, label)
% Of the inputs bad those at fault only because values are missing, by id, with the names
% of the values: a row of cells per language. The data of a turbine that nobody published are
% missing and not wrong.
blank = struct();
for id = reshape(bad, 1, [])
    if isfield(in, id{1}) && isnumeric(in.(id{1})) && all(isnan(in.(id{1})(:)))
        blank.(id{1}) = reshape(label.(id{1}), 2, 1);
    end
end
tables = {'rotors', 'J_kgm2',  'part',  'torsion_blank_rotors', {'torsion_rotor_inertia', 'torsion_propeller_inertia'}
          'links',  'k',       'link',  'torsion_blank_links',  {'torsion_fault_stiffness'}};
for t = tables.'
    codes = {faults(strcmp({faults.field}, t{1})).code};
    if isempty(codes) || ~all(ismember(codes, t{5}))
        continue
    end
    rows = in.(t{1});
    rows = rows(isnan(rows.(t{2})) & ~cellfun(@isempty, rows.name), :);
    if height(rows) == numel(codes)
        names = cellfun(@(x) reshape(say(t{4}, word(t{3}, x)), 2, 1), reshape(rows.name, 1, []), 'UniformOutput', false);
        blank.(t{1}) = [names{:}];
    end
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
