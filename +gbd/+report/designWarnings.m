function W = designWarnings(res)
%DESIGNWARNINGS The warnings of a design result, as the Design result page lists them.
%   W = gbd.report.designWarnings(res) is the warning list of the gbd.run result res
%   in the form of a calculator's warnings (gbd.calc.warn: code, field, severity,
%   msg_tr/en, action_tr/en), errors first, then warnings, then information:
%     run_failed     error, no field: a run without a design; the message is the run's
%     cs23_mtow      warning, field MTOW_kg, when MTOW_kg is above 8,618 kg: the sentence
%                    of gbd.lib.studyNotice on CS 23, and the action to decrease MTOW to
%                    8,618 kg or below, above which the CS 23 rule does not apply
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
        both(@(l) sprintf(T.(l).design_warn_cs23_action, gbd.ui.fmt(cs23, l))));
end

if ~design
    return
end

W = [W, bearingSpeeds(res, T)];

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

function W = bearingSpeeds(res, T)
% The bearing_speed warnings of the main bearings of the design of res.
W = gbd.calc.warn();
P = gbd.arch.parts(res);
if isempty(P.bearings)
    return
end
C = gbd.calc.bearing.catalog();
types = struct('roller', 'cyl_roller', 'QJ', 'four_point');
for b = reshape(P.bearings, 1, [])
    if ~isfield(types, b.type)
        continue
    end
    rows = C(C.type == string(types.(b.type)) & C.d == b.d, :);
    if isempty(rows)
        continue
    end
    [nlim, j] = max(rows.n_lim);
    n = b.n * b.in.overspeed;
    DN = b.ref.DN;
    if n > nlim && DN <= b.in.DN_max
        part = char(rows.designation(j));
        f = @(x, l) gbd.ui.fmt(x, l, 'Significant', 6);
        msg = arrayfun(@(l) sprintf(T.(l{1}).design_warn_bearing_speed_msg, b.(['label_' l{1}]), ...
            f(n, l{1}), part, f(nlim, l{1}), f(DN, l{1}), f(b.in.DN_max, l{1})), {'tr', 'en'}, ...
            'UniformOutput', false);
        action = arrayfun(@(l) sprintf(T.(l{1}).design_warn_bearing_speed_action, part, ...
            f(n, l{1})), {'tr', 'en'}, 'UniformOutput', false);
        W(end + 1) = gbd.calc.warn('bearing_speed', '', 'warning', msg, action); %#ok<AGROW>
    end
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
