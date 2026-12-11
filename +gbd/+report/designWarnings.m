function W = designWarnings(res)
%DESIGNWARNINGS The warnings of a design result, as the Design result page lists them.
%   W = gbd.report.designWarnings(res) is the warning list of the gbd.run result res
%   in the form of a calculator's warnings (gbd.calc.warn: code, field, severity,
%   msg_tr/en, action_tr/en), errors first, then warnings, then information:
%     run_failed     error, no field: a run without a design; the message is the run's
%     cs23_mtow      warning, field MTOW_kg, when MTOW_kg is above 8,618 kg: the sentence
%                    of gbd.lib.studyNotice on CS 23, and the action to compute the
%                    propeller shaft's gyroscopic case again in the Shaft tool with the
%                    rates of the aircraft's own certification basis, since above that
%                    mass the CS 23 rule does not apply
%     bearing_speed  warning, no field, one per main bearing of the design
%                    (gbd.arch.parts) whose speed with the overspeed factor, n k_os, is
%                    above the limiting speed of the fastest catalogue bearing of its
%                    type and bore (gbd.calc.bearing.catalog: a roller a cylindrical
%                    roller bearing, a QJ a four-point contact ball bearing) while its DN
%                    is within the design's DN limit: the design assumes an
%                    aviation-grade bearing with jet lubrication, where DN governs
%                    (Lynwander, Gear Drive Systems, Ch. 4, p. 145), and the catalogue
%                    part is not fit for that speed as such. A warning, not information:
%                    the design stands, but the bearing to buy is the user's choice to
%                    make, and the catalogue part would fail
%     bearing_capacity  warning, no field, one per main bearing of the design for which
%                    no catalogue bearing of its type and bore has both C >= C_req and
%                    C0 >= C0_req, the required basic ratings the design sized it to
%                    (legacy bearing_req: L10_req, s0_min; no aISO). The design stands:
%                    it sizes main bearings by these ratings only, not by a part
%     bearing_bore   warning, no field, one per main bearing whose bore is not in the
%                    catalogue for its type: not verified, never passed; the catalogue's
%                    bore range and the required ratings named
%     prop_moment    warning, no field, when the propeller shaft's fatigue moment M_alt
%                    (with the study's fixed 1P bending moment, legacy rgb_inputs M_1P,
%                    not scaled) is above its limit-load moment M_lim (this propeller's
%                    weight at the load factor and its gyroscopic moment): a load set
%                    that contradicts itself, by which the shaft and its bearings were
%                    sized
%     shaft_deflection  warning, no field, one per shaft of the design whose deflection
%                    check in the Shaft tool (gbd.calc.shaft.compute on the tool's
%                    defaults and the shaft's design set, gbd.calc.shaft.designSets) is a
%                    finding: the tool's limit with its source, its message and its
%                    action. The design sizes shaft diameters by strength only
%     experimental   information, field architecture, when the architecture shown is
%                    experimental (gbd.arch.label); the action names the validated ones
%     study_fixed    information, no field, for every run with a design: the fixed load
%                    and layout assumptions of the T700 study with their values, as the
%                    sentence of gbd.lib.studyNotice names them (when the case leaves the
%                    study, gbd.lib.differsFromStudy, that they are not scaled), in words
%                    without raw symbols, and the tools they can be examined in
%   Every text in both languages, its numbers in the format of each (gbd.ui.fmt). An
%   empty res gives the empty list.

W = gbd.calc.warn();
if isempty(res)
    return
end
S = struct();
if isfield(res, 'params') && isstruct(res.params)
    S = res.params;
end
T = struct('tr', gbd.ui.str('tr'), 'en', gbd.ui.str('en'));
langs = {'tr', 'en'};
both = @(f) cellfun(f, langs, 'UniformOutput', false);
design = isequal(res.ok, true) && isfield(res, 'R') && isstruct(res.R) && isfield(res.R, 'best') ...
    && ~isempty(res.R.best);

if ~isequal(res.ok, true)
    W(end + 1) = gbd.calc.warn('run_failed', '', 'error', {res.message, res.message_en}, ...
        both(@(l) sprintf(T.(l).design_warn_run_failed_action, ...
        gbd.ui.str('tool_design_arch_title', l))));
end

cs23 = 8618;                                % kg, the largest MTOW of CS 23 (commuter category)
if isfield(S, 'MTOW_kg') && isnumeric(S.MTOW_kg) && isscalar(S.MTOW_kg) && S.MTOW_kg > cs23
    W(end + 1) = gbd.calc.warn('cs23_mtow', 'MTOW_kg', 'warning', ...
        both(@(l) sprintf(T.(l).note_study_mtow, gbd.ui.fmt(S.MTOW_kg, l))), ...
        both(@(l) sprintf(T.(l).design_warn_cs23_action, gbd.ui.str('tool_calc_shaft_title', l), ...
        gbd.ui.fmt(cs23, l))));
end

if ~design
    return
end

P = gbd.arch.parts(res);
W = [W, mainBearings(P, T), propellerMoment(P, T), shaftDeflections(res, T)];

code = char(res.arch);
if strcmp(gbd.arch.label(code).label, 'experimental')
    L = gbd.arch.label(code);
    W(end + 1) = gbd.calc.warn('experimental', 'architecture', 'info', ...
        both(@(l) sprintf(T.(l).design_warn_experimental_msg, archName(code, l), L.(['basis_' l]))), ...
        both(@(l) validatedAction(res, l, T.(l))));
end

if gbd.lib.differsFromStudy(S, code)
    msg = both(@(l) T.(l).design_warn_study_fixed_differs);
else
    msg = both(@(l) T.(l).design_warn_study_fixed_study);
end
W(end + 1) = gbd.calc.warn('study_fixed', '', 'info', msg, ...
    both(@(l) sprintf(T.(l).design_warn_study_fixed_action, gbd.ui.str('tool_design_trace_title', l), ...
    gbd.ui.str('tool_calc_shaft_title', l), gbd.ui.str('tool_calc_bearing_title', l))));
end

% ================================================================ local functions

function W = mainBearings(P, T)
% The bearing_speed, bearing_capacity and bearing_bore warnings of the main bearings of
% the parts P of a design, from one catalogue lookup per bearing.
W = gbd.calc.warn();
if isempty(P.bearings)
    return
end
C = gbd.calc.bearing.catalog();
types = struct('roller', 'cyl_roller', 'QJ', 'four_point');
f = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6);
up = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6, 'Round', 'up');   % a least value
trace = @(l) gbd.ui.str('tool_design_trace_title', l);
for b = reshape(P.bearings, 1, [])
    if ~isfield(types, b.type)
        continue
    end
    kind = C(C.type == string(types.(b.type)), :);
    rows = kind(kind.d == b.d, :);
    Creq = b.ref.C_req;
    C0req = b.ref.C0_req;
    if isempty(rows)
        % not in the catalogue: not verified, never passed
        msg = inBoth(@(l) sprintf(T.(l).design_warn_bearing_bore_msg, b.(['label_' l]), ...
            f(b.d, l), f(min(kind.d), l), f(max(kind.d), l), up(Creq, l), up(C0req, l), trace(l)));
        action = inBoth(@(l) sprintf(T.(l).design_warn_bearing_bore_action, f(b.d, l), ...
            up(Creq, l), up(C0req, l), f(min(kind.d), l), f(max(kind.d), l)));
        W(end + 1) = gbd.calc.warn('bearing_bore', '', 'warning', msg, action); %#ok<AGROW>
        continue
    end
    [nlim, j] = max(rows.n_lim);
    n = b.n * b.in.overspeed;
    DN = b.ref.DN;
    if n > nlim && DN <= b.in.DN_max
        part = char(rows.designation(j));
        msg = inBoth(@(l) sprintf(T.(l).design_warn_bearing_speed_msg, b.(['label_' l]), ...
            f(n, l), part, f(nlim, l), f(DN, l), f(b.in.DN_max, l)));
        action = inBoth(@(l) sprintf(T.(l).design_warn_bearing_speed_action, part, f(n, l)));
        W(end + 1) = gbd.calc.warn('bearing_speed', '', 'warning', msg, action); %#ok<AGROW>
    end
    % the required basic ratings (the design's basis): one bearing must meet both
    if ~any(rows.C >= Creq & rows.C0 >= C0req)
        msg = inBoth(@(l) sprintf(T.(l).design_warn_bearing_capacity_msg, b.(['label_' l]), ...
            f(b.d, l), up(Creq, l), up(C0req, l), trace(l), f(max(rows.C), l), f(max(rows.C0), l)));
        action = inBoth(@(l) sprintf(T.(l).design_warn_bearing_capacity_action, up(Creq, l), ...
            up(C0req, l), gbd.ui.str('tool_calc_bearing_title', l)));
        W(end + 1) = gbd.calc.warn('bearing_capacity', '', 'warning', msg, action); %#ok<AGROW>
    end
end
end

function W = propellerMoment(P, T)
% The prop_moment warning when the propeller shaft's fatigue moment, with the study's
% fixed 1P moment, is above its limit-load moment.
W = gbd.calc.warn();
k = find(strcmp({P.shafts.key}, 'prop'), 1);
if isempty(k) || ~(P.shafts(k).M_alt > P.shafts(k).M_lim)
    return
end
s = P.shafts(k);
f = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6);
down = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6, 'Round', 'down');   % a largest value
msg = inBoth(@(l) sprintf(T.(l).design_warn_prop_moment_msg, upper1(s.(['label_' l])), ...
    f(s.M_alt, l), down(s.M_lim, l), f(s.in.M_1P, l)));
action = inBoth(@(l) sprintf(T.(l).design_warn_prop_moment_action, ...
    gbd.ui.str('tool_calc_shaft_title', l), gbd.ui.str('tool_calc_bearing_title', l), ...
    down(s.M_lim, l)));
W(end + 1) = gbd.calc.warn('prop_moment', '', 'warning', msg, action);
end

function W = shaftDeflections(res, T)
% The shaft_deflection warnings: each shaft of the design whose deflection check in the
% Shaft tool, on the tool's defaults and the shaft's design set, is a finding; the
% tool's own message, action, limit and source.
W = gbd.calc.warn();
sets = gbd.calc.shaft.designSets(res);
if isempty(sets)
    return
end
base = gbd.calc.defaults(gbd.calc.shaft.spec());
for s = reshape(sets, 1, [])
    in = base;
    for id = reshape(fieldnames(s.values), 1, [])
        in.(id{1}) = s.values.(id{1});
    end
    out = gbd.calc.shaft.compute(in);
    c = out.checks(strcmp({out.checks.id}, 'deflection'));
    w = out.warnings(strcmp({out.warnings.code}, 'shaft_deflection'));
    if isempty(c) || ~strcmp(c.state, 'finding') || isempty(w)
        continue
    end
    tool = @(l) gbd.ui.str('tool_calc_shaft_title', l);
    msg = inBoth(@(l) sprintf(T.(l).design_warn_shaft_deflection_msg, s.(['label_' l]), ...
        w.(['msg_' l]), tool(l), gbd.ui.str('shaft_src_ylim_mm', l)));
    action = inBoth(@(l) sprintf(T.(l).design_warn_shaft_deflection_action, tool(l), ...
        w.(['action_' l])));
    W(end + 1) = gbd.calc.warn('shaft_deflection', '', 'warning', msg, action); %#ok<AGROW>
end
end

function c = inBoth(f)
% f(lang) for 'tr' and 'en', as {tr, en}.
c = {f('tr'), f('en')};
end

function s = upper1(s)
% s with its first letter in upper case.
if ~isempty(s)
    s(1) = upper(s(1));
end
end

function s = archName(code, lang)
% The code of an architecture with its short name, as 'M4 (tek planet kademesi)'; the
% code alone for one without a dictionary row.
T = gbd.ui.str(lang);
key = ['arch_' code '_short'];
s = code;
if isvarname(key) && isfield(T, key)
    s = sprintf('%s (%s)', code, T.(key));
end
end

function s = validatedAction(res, lang, T)
% The action of the experimental warning: the validated architectures of the catalog of
% the run, by name, or that there is none yet; the Validation tool named.
codes = {res.catalog.code};
ok = codes(cellfun(@(c) strcmp(gbd.arch.label(c).label, 'validated'), codes));
tool = gbd.ui.str('tool_design_validation_title', lang);
if isempty(ok)
    s = sprintf(T.design_warn_experimental_none, tool);
else
    s = sprintf(T.design_warn_experimental_some, strjoin(cellfun(@(c) archName(c, lang), ok, ...
        'UniformOutput', false), ', '), tool);
end
end
