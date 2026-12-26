function r = calcStep(C, entry)
%CALCSTEP A calculator with every input set it takes from the design.
%   entry is its row of gbd.tools.catalog. Each set stands in the calculator's defaults, as
%   its page puts it there. An entry per set: 'finding' or 'not_evaluated' with the checks and
%   the warnings behind it, 'error' when the calculator stopped or its result breaks the
%   contract of gbd.calc.validateOut. A plain planet bearing tried in place of the rolling
%   ones of the design is no part of it: its entry is 'ok' whatever it found, and says so.
%   The value is a struct array of the calculations that gave a result, the first ten of a
%   page with more sets (the tolerance frames of a design): entry, label_tr, label_en, in, out.

say = @gbd.calc.shared.say;
S = entry.calc();
if isempty(S.fromDesign)
    r = gbd.accept.outcome('not_evaluated', say('accept_calc_by_hand'));
    return
end
sets = S.fromDesign(C.got.design);
if isempty(sets)
    r = gbd.accept.outcome('skipped', say('accept_calc_no_part'));
    return
end
tried = strcmp(entry.id, 'calc.plainbearing') && ~gbd.arch.stage.isPlain(C.got.design.params);
items = gbd.accept.item();
MOST = 10;                          % of a page with many sets (the tolerance frames) so many go on to the reports
runs = struct('entry', {}, 'label_tr', {}, 'label_en', {}, 'in', {}, 'out', {});
for s = reshape(sets, 1, [])
    label = {s.label_tr, s.label_en};
    in = gbd.calc.defaults(S);
    for id = reshape(fieldnames(s.values), 1, [])
        if isfield(in, id{1})
            in.(id{1}) = s.values.(id{1});
        end
    end
    try
        out = entry.compute(in);
        gbd.calc.validateOut(out, S);
    catch err
        items(end + 1) = gbd.accept.item(label, 'error', errorText(err)); %#ok<AGROW>
        continue
    end
    if numel(runs) < MOST
        runs(end + 1) = struct('entry', entry, 'label_tr', label{1}, 'label_en', label{2}, ...
            'in', in, 'out', out); %#ok<AGROW>
    end
    [state, why] = judge(out);
    if tried
        [state, why] = deal('ok', say('accept_calc_tried', {out.summary_tr, out.summary_en}));
    end
    items(end + 1) = gbd.accept.item(label, state, why); %#ok<AGROW>
end
r = gbd.accept.outcome(items, [], runs);
end

function [state, why] = judge(out)
% The state of a result, from its headline and its checks, and the checks behind it.
states = {out.headline.state, gbd.calc.shared.overallState(out.checks)};
if isempty(out.checks)
    states = states(1);
end
why = {out.summary_tr, out.summary_en};
if any(strcmp(states, 'finding'))
    state = 'finding';
elseif any(strcmp(states, 'not_evaluated'))
    state = 'not_evaluated';
else
    state = 'ok';
    return
end
c = out.checks(strcmp({out.checks.state}, state));
w = out.warnings(strcmp({out.warnings.severity}, 'error') ...
    | (strcmp(state, 'not_evaluated') & strcmp({out.warnings.severity}, 'warning')));
if ~isempty(c) || ~isempty(w)
    why = {reasonOf(c, w, 'tr'), reasonOf(c, w, 'en')};
end
end

function t = reasonOf(c, w, lang)
% The checks c, then the warnings w they rest on with what to do.
parts = {};
for x = reshape(c, 1, [])
    parts{end + 1} = checkText(x, lang); %#ok<AGROW>
end
for x = reshape(w, 1, [])
    parts{end + 1} = strtrim([x.(['msg_' lang]) ' ' x.(['action_' lang])]); %#ok<AGROW>
end
t = strjoin(parts, ' ');
end

function t = checkText(c, lang)
% A check in words: its name and its reason, or its value beside its limit without one.
t = c.(['label_' lang]);
why = strtrim(c.(['reason_' lang]));
if isempty(why) && isnumeric(c.value) && isnumeric(c.limit)
    unit = strtrim(regexprep(c.unit, '^–$', ''));
    why = strtrim(sprintf(gbd.ui.str('accept_check_value', lang), gbd.ui.fmt(c.value, lang), ...
        gbd.ui.fmt(c.limit, lang), unit));
end
if ~isempty(why)
    t = [t ': ' why];
end
if ~any(t(end) == '.!?')
    t = [t '.'];
end
end
