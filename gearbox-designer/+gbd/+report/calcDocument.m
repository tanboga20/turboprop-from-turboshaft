function [B, Y] = calcDocument(entry, S, in, out, origins, design)
%CALCDOCUMENT The full report of a calculation as a document in both languages.
%   B = gbd.report.calcDocument(entry, S, in, out)
%   B = gbd.report.calcDocument(entry, S, in, out, origins, design)
%   [B, Y] = ...    Y the story of the calculator, [] when it has none
%
%   entry is the catalog entry of the calculator (gbd.tools.catalog), S its page definition,
%   in the inputs and out their result. origins says per input id where its value comes
%   from: a struct with kind 'default', 'user' or 'design' and, for a design, title_tr and
%   title_en of its step; an input it does not hold is the user's when it differs from its
%   default. design {tr, en} names the design the values come from; {} for none.
%   B (gbd.report.doc.new) is written for a reader who has not seen the app:
%     lead      the answer in a sentence with its state (the lead of the story, otherwise
%               the main result), how the checks stand, what to do about a finding
%     purpose   what the calculation answers
%     inputs    every input with symbol, value, unit and where this value comes from, a line
%               each; those this calculation does not use are named
%     method    the steps of the story, each formula in symbols and with its numbers; the
%               formula lines of the page for a calculator without a story
%     results   every row with the step that finds it; a row without a step says below it
%               how it was found
%     figures   the drawings of the result
%     checks    each check with its numbers, what it means and what to do
%     actions   the warnings, the gravest first
%     limits    what was not evaluated, not covered or covered in part, and the assumptions
%     sources   the documents of the formulas by the number each formula gives, and the
%               sources of the values
%     appendix  how the value of each input is chosen, and the terms of the report
%   A sentence that stands under many inputs is written once. A step whose values are
%   missing (an invalid input) is left out, and the section says so.

if nargin < 5 || isempty(origins)
    origins = struct();
end
if nargin < 6
    design = {};
end
B = gbd.report.doc.new(strrep(entry.id, '.', '_'), {entry.title_tr, entry.title_en});
Y = [];
story = storyOf(entry.id);
if ~isempty(story)
    Y = story(in, out);
end
cause = gbd.ui.resultCause(out);

[steps, at, cited] = methodBlocks(S, in, out, Y);
B = gbd.report.doc.add(B, 'lead', leadBlocks(out, Y));
B = gbd.report.doc.add(B, 'purpose', purposeBlocks(entry, Y, design));
B = gbd.report.doc.add(B, 'inputs', inputBlocks(S, in, origins, Y));
B = gbd.report.doc.add(B, 'method', steps);
if ~isempty(out.rows)
    B = gbd.report.doc.add(B, 'results', resultBlocks(out.rows, at, cause, Y, entry));
else
    B = gbd.report.doc.add(B, 'results', paragraph('calcdoc_no_rows'));
end
B = gbd.report.doc.add(B, 'figures', cellfun(@gbd.report.doc.figure, out.figures, 'UniformOutput', false));
B = gbd.report.doc.add(B, 'checks', checkBlocks(out.checks, Y, cause));
B = gbd.report.doc.add(B, 'actions', actionBlocks(out, S));
B = gbd.report.doc.add(B, 'limits', limitBlocks(S, out, Y));
B = gbd.report.doc.add(B, 'sources', sourceBlocks(S, cited));
B = gbd.report.doc.add(B, 'appendix', detailBlocks(entry, S));
B = gbd.report.doc.add(B, 'appendix', termBlocks(B));
end

function h = storyOf(id)
% The story of the calculator id, a fixed handle, so the compiled app finds it; [] when
% its package has none.
stories = {
    'calc.gearpair',      @gbd.calc.gearpair.story
    'calc.planetary',     @gbd.calc.planetary.story
    'calc.bearing',       @gbd.calc.bearing.story
    'calc.plainbearing',  @gbd.calc.plainbearing.story
    'calc.shaft',         @gbd.calc.shaft.story
    'calc.shafthub',      @gbd.calc.shafthub.story
    'calc.bolt',          @gbd.calc.bolt.story
    'calc.efficiency',    @gbd.calc.efficiency.story
    'calc.lube',          @gbd.calc.lube.story
    'calc.thermal',       @gbd.calc.thermal.story
    'calc.film',          @gbd.calc.film.story
    'calc.special',       @gbd.calc.special.story
    'calc.fits',          @gbd.calc.fits.story
    'calc.gdt',           @gbd.calc.gdt.story
    'calc.stack',         @gbd.calc.stack.story
    'calc.noise',         @gbd.calc.noise.story
    'calc.blade',         @gbd.calc.blade.story
    'advanced.toothfea',   @gbd.calc.toothfea.story
    'advanced.carrierfea', @gbd.calc.carrierfea.story
    'advanced.housingfea', @gbd.calc.housingfea.story
    'advanced.housingtherm', @gbd.calc.housingtherm.story
    'advanced.torsion',    @gbd.calc.torsion.story
    'production.heat',    @gbd.calc.heat.story
    'production.cutplan', @gbd.calc.cutplan.story
    };
h = stories(strcmp(stories(:, 1), id), 2);
if isempty(h) || isempty(which(func2str(h{1})))
    h = [];
else
    h = h{1};
end
end

% ---------------------------------------------------------------- the sections

function blocks = leadBlocks(out, Y)
% The answer in a sentence, how the checks stand, and what to do about a finding. Without
% the sentence of a story: the main result and the summary of the page.
h = out.headline;
told = ~isempty(Y) && isfield(Y, 'lead_tr') && ~isempty(Y.lead_tr);
if told
    line = {Y.lead_tr, Y.lead_en};
else
    line = cell(1, 2);
    langs = {'tr', 'en'};
    for j = 1:2
        [~, ~, line{j}] = gbd.ui.resultCause(out, langs{j});
    end
end
blocks = {gbd.report.doc.text(line{:}, 'Style', 'big', 'State', h.state)};
found = strcmp({out.checks.state}, 'finding');
open = strcmp({out.checks.state}, 'not_evaluated');
n = numel(out.checks);
if any(found)
    t = say('calcdoc_lead_finding', n, nnz(found), labels(out.checks(found)));
elseif any(open)
    t = say('calcdoc_lead_open', n, nnz(open), labels(out.checks(open)));
elseif n > 0
    t = say('calcdoc_lead_pass', n);
else
    t = say('calcdoc_lead_none');
end
blocks{end + 1} = gbd.report.doc.text(t{:});
if ~told
    blocks{end + 1} = gbd.report.doc.text(out.summary_tr, out.summary_en);
end
if any(found) || any(open)
    W = ordered(out.warnings);
    W = W(~strcmp({W.severity}, 'info'));
    if ~isempty(W)
        t = say('calcdoc_lead_action', {W(1).action_tr, W(1).action_en});
        blocks{end + 1} = gbd.report.doc.text(t{:});
    end
end
end

function blocks = purposeBlocks(entry, Y, design)
if isempty(Y)
    blocks = {gbd.report.doc.text(entry.summary_tr, entry.summary_en)};
else
    blocks = cellfun(@(tr, en) gbd.report.doc.text(tr, en), cellstr(Y.purpose_tr), cellstr(Y.purpose_en), ...
        'UniformOutput', false);
end
if ~isempty(design)
    t = say('calcdoc_design', reshape(design, 1, 2));
    blocks{end + 1} = gbd.report.doc.text(t{:});
end
end

function blocks = inputBlocks(S, in, origins, Y)
% The inputs by section, a line each; those the story names as not used, only by their
% labels.
unused = {};
if ~isempty(Y)
    unused = Y.unused;
end
D = reshape(S.inputs(~ismember({S.inputs.id}, unused)), 1, []);
C = cell(numel(D), 6);
kinds = cell(1, numel(D));
tables = {};
for k = 1:numel(D)
    d = D(k);
    v = in.(d.id);
    [kinds{k}, from] = inputOrigin(d, v, origins);
    switch d.type
        case 'choice'
            value = {'—', '—'};
            if ~isempty(v)
                key = ['choice_' d.id '_' char(v)];
                value = {gbd.ui.str(key, 'tr'), gbd.ui.str(key, 'en')};
            end
        case 'table'
            value = say('calcdoc_below');
            if istable(v)
                tables{end + 1} = gbd.report.doc.table(v, [], 'Title', {d.label_tr, d.label_en}); %#ok<AGROW>
            end
        otherwise
            value = v;
            if isempty(v)
                from = say('calcdoc_origin_empty');
                kinds{k} = 'empty';
            end
    end
    unit = d.unit;
    if strcmp(d.type, 'table')
        unit = '';
    end
    C(k, :) = {{d.section_tr, d.section_en}, {d.label_tr, d.label_en}, d.symbol, value, unit, from};
end
W = columns({'section', 'group', []; 'input', 'text', 35; 'symbol', 'symbol', 9; 'value', 'number', 17; ...
    'unit', 'text', 8; 'origin', 'text', 31});
t = say('calcdoc_inputs', numel(D));                % and how many of each kind, none left out as 0
steps = unique(cellfun(@(f) f{1}, C(strcmp(kinds, 'design'), 6), 'UniformOutput', false));
for kind = {'user', 'design', 'default'}
    of = strcmp(kinds, kind{1});
    if ~any(of)
        continue
    end
    one = say(['calcdoc_inputs_' kind{1}], nnz(of));
    if strcmp(kind{1}, 'design') && isscalar(steps) && nnz(of) > 1
        one = say('calcdoc_inputs_step', nnz(of), C{find(of, 1), 6});   % one step: said once
        C(of, 6) = {say('calcdoc_origin_design')};
    end
    t = strcat(t, {' '}, one);
end
t = strcat(t, {' '}, say('calcdoc_inputs_appendix'));
blocks = [{gbd.report.doc.text(t{:}), gbd.report.doc.table(C, W)}, tables];
if ~isempty(unused)
    t = say('calcdoc_unused', labels(S.inputs(ismember({S.inputs.id}, unused))));
    blocks{end + 1} = gbd.report.doc.text(t{:}, 'Style', 'note');
end
end

function [blocks, at, cited] = methodBlocks(S, in, out, Y)
% The steps of the story with their formulas; without a story the formula lines of the page.
% at gives per result row {id, number} the step that finds it, cited the documents of the
% formulas, a formula naming its own by its number in this list.
at = cell(0, 2);
cited = cell(1, 0);
if isempty(Y)
    t = say('calcdoc_method_plain');
    lines = cellfun(@(tr, en) gbd.report.doc.formula({tr, en}, 'TeX'), S.panels.formulas_tr, S.panels.formulas_en, ...
        'UniformOutput', false);
    blocks = [{gbd.report.doc.text(t{:})}, lines];
    return
end
known = [rowValues(out.rows); inputValues(S, in)];
blocks = {};
no = 0;
left = 0;
heading = {'', ''};
said = cell(0, 2);                                  % the symbols this step has explained
for s = reshape(Y.steps, 1, [])
    if ~isempty(s.title_tr)
        heading = {s.title_tr, s.title_en};
    end
    [f, ok] = formulaOf(s, known, out);
    if ~ok
        left = left + 1;
        if ~isempty(s.symbol)                       % nor the steps that need this value
            known = [{s.symbol, NaN, '', '', ''}; known]; %#ok<AGROW>
        end
        continue
    end
    if ~isempty(heading{1})
        no = no + 1;
        blocks{end + 1} = gbd.report.doc.text(sprintf('%d. %s', no, heading{1}), ...
            sprintf('%d. %s', no, heading{2}), 'Style', 'heading'); %#ok<AGROW>
        heading = {'', ''};
        said = cell(0, 2);
    end
    if ~isempty(s.text_tr)
        blocks{end + 1} = gbd.report.doc.text(s.text_tr, s.text_en); %#ok<AGROW>
    end
    if ~isempty(f)
        if ~isempty(s.row)
            at(end + 1, :) = {s.row, no}; %#ok<AGROW>
        end
        if ~isempty(f.source_tr) && ~any(strcmp(f.source_tr, {'–', '-'}))
            [cited, f.source_tr, f.source_en] = cite(cited, f.source_tr, f.source_en);
        else
            [f.source_tr, f.source_en] = deal('');
        end
        whole = f.values;
        [f, said] = explainedOnce(f, said);
        blocks{end + 1} = f; %#ok<AGROW>
        f.values = whole;
        if isempty(s.row) && ~isempty(s.symbol)     % a value on the way, for the next steps
            x = gbd.report.doc.fill(f.tpl, f.values, 'en').value;
            known = [{s.symbol, x, s.unit, s.label_tr, s.label_en}; known]; %#ok<AGROW>
        end
    end
end
if isempty(blocks)
    blocks = {paragraph('calcdoc_steps_none')};
    return
end
blocks = [{paragraph('calcdoc_method')}, blocks];
if left > 0
    t = say('calcdoc_steps_left', left);
    blocks{end + 1} = gbd.report.doc.text(t{:});
end
end

function [f, said] = explainedOnce(f, said)
% The formula without the labels of the symbols its step has explained before with the same
% value; said is the list {symbol, value; ...} of those.
used = regexp(f.tpl, '(?<=«)[^«»]+(?=»)', 'match');
for u = unique(used, 'stable')
    k = find(strcmp(f.values(:, 1), u{1}), 1);
    old = strcmp(said(:, 1), u{1});
    if any(cellfun(@(x) isequal(x, f.values{k, 2}), said(old, 2)))
        f.values(k, 4:5) = {''};
    else
        said(end + 1, :) = f.values(k, 1:2); %#ok<AGROW>
    end
end
end

function [cited, tr, en] = cite(cited, tr, en)
% The documents of a source, each once in cited, and the source as their numbers: '[2, 5]'.
parts = {regexp(tr, ';\s+(?=[A-Za-zÇĞİÖŞÜçğıöşü])', 'split'), regexp(en, ';\s+(?=[A-Za-z])', 'split')};
if numel(parts{1}) ~= numel(parts{2})
    parts = {{tr}, {en}};
end
no = zeros(1, numel(parts{1}));
for k = 1:numel(no)
    j = find(cellfun(@(c) strcmp(c{1}, parts{1}{k}), cited), 1);
    if isempty(j)
        cited{end + 1} = {parts{1}{k}, parts{2}{k}}; %#ok<AGROW>
        j = numel(cited);
    end
    no(k) = j;
end
[tr, en] = deal(['[' strjoin(arrayfun(@num2str, unique(no), 'UniformOutput', false), ', ') ']']);
end

function [f, ok] = formulaOf(s, known, out)
% The formula block of step s ([] for a step without one); ok false when its row or the
% value of one of its symbols is missing, or when the row holds another value than the
% formula gives, because the calculation keeps to the range of the relation. A symbol that is not known at all is missing
% only when the result is not complete; otherwise the story is wrong and the formula says so.
rows = out.rows;
whole = ~isnan(out.headline.value) && ~any(strcmp({out.checks.state}, 'not_evaluated'));
f = [];
ok = true;
if isempty(s.tpl)
    return
end
V = [s.values; known];
used = regexp(s.tpl, '(?<=«)[^«»]+(?=»)', 'match');
for u = used
    k = find(strcmp(V(:, 1), u{1}), 1);
    if (isempty(k) && ~whole) || (~isempty(k) && (isempty(V{k, 2}) || any(isnan(V{k, 2}))))
        ok = false;
        return
    end
end
[symbol, unit, result, source] = deal(s.symbol, s.unit, [], {s.source_tr, s.source_en});
if ~isempty(s.row)
    r = rows(strcmp({rows.id}, s.row));
    if isempty(r)
        ok = false;
        return
    end
    [symbol, unit, result] = deal(r(1).symbol, r(1).unit, r(1).value);
    if isempty(s.source_tr)
        source = gbd.report.calcSource(r(1).source);
    end
end
f = gbd.report.doc.formula(s.tpl, V, result, unit, 'Symbol', symbol, 'Source', source);
if ~isempty(result) && isfinite(result)             % outside the range of its relation: left out
    x = gbd.report.doc.fill(s.tpl, f.values, 'en').value;
    ok = isreal(x) && abs(x - result) <= 1e-6 * max(abs(result), 1e-9);
end
end

function blocks = resultBlocks(R, at, cause, Y, entry)
% Every row. With a story: the number of its step, and how it was found only for a row
% without one; without a story how each was found. That a value is of this calculation itself
% is said once.
own = say('calcdoc_source_tool', {entry.title_tr, entry.title_en});
silent = false;
C = cell(numel(R), 6);
for k = 1:numel(R)
    r = R(k);
    j = find(strcmp(at(:, 1), r.id), 1);
    where = NaN;
    note = {'', ''};
    if ~isempty(j)
        where = at{j, 2};
    else
        from = gbd.report.calcSource(r.source);
        if strcmp(from{1}, own{1})
            from = {'', ''};
            silent = true;
        end
        note = {how(r.method_tr, from{1}, 'tr'), how(r.method_en, from{2}, 'en')};
    end
    C(k, :) = {{r.label_tr, r.label_en}, r.symbol, r.value, r.unit, where, note};
end
W = columns({'quantity', 'text', 50; 'symbol', 'symbol', 12; 'value', 'number', 18; 'unit', 'text', 12; ...
    'step', 'number', 8; 'how', 'note', []});
if isempty(Y)
    C(:, 5) = [];
    W(5) = [];
end
[C, shared] = sharedNotes(C);
blocks = [{gbd.report.doc.table(C, W, 'Cause', cause)}, shared];
if ~isempty(at)
    t = say('calcdoc_results');
    if silent
        t = strcat(t, {' '}, say('calcdoc_results_own'));
    end
    blocks = [{gbd.report.doc.text(t{:})}, blocks];
end
end

function [C, blocks] = sharedNotes(C)
% A note that stands under three rows of the results or more is said once, in a list under
% the table that names the values by their symbols.
notes = cellfun(@(n) n{1}, C(:, end), 'UniformOutput', false);
[names, ~, k] = unique(notes, 'stable');
often = find(accumarray(k(:), 1).' >= 3 & ~cellfun(@isempty, reshape(names, 1, [])));
[tr, en] = deal({});
for o = often
    at = find(k == o).';
    who = {'', ''};
    for j = 1:2
        s = cellfun(@(sym, label) nameOf(sym, label{j}), C(at, 2), C(at, 1), 'UniformOutput', false);
        who{j} = strjoin(unique(s, 'stable'), ', ');
    end
    note = C{at(1), end};
    tr{end + 1} = [who{1} ': ' note{1}]; %#ok<AGROW>
    en{end + 1} = [who{2} ': ' note{2}]; %#ok<AGROW>
    C(at, end) = {{'', ''}};
end
blocks = {};
if ~isempty(tr)
    blocks = {paragraph('calcdoc_results_shared'), gbd.report.doc.text(tr, en)};
end
end

function s = nameOf(symbol, label)
% A value as a list names it: its symbol, its label without one.
s = label;
if ~isempty(symbol)
    part = regexp(regexprep(symbol, '_(\w)$', '_{$1}'), '^(.*?)_\{(.*)\}$', 'tokens', 'once');
    if isempty(part)
        s = gbd.ui.sym(symbol, 'plain');
    else                                            % as a text writes it: K_Hβ
        s = [gbd.ui.sym(part{1}, 'plain') '_' gbd.ui.sym(part{2}, 'plain')];
    end
end
end

function s = how(method, source, lang)
% How a row was found, and its source.
s = method;
if ~any(strcmp(source, {'', '–', '-'}))
    s = sprintf(gbd.ui.str('calcdoc_how', lang), regexprep(method, '[.\s]+$', ''), source);
end
end

function blocks = checkBlocks(K, Y, cause)
blocks = cell(1, numel(K));
for k = 1:numel(K)
    c = K(k);
    meaning = {'', ''};
    next = {'', ''};
    if ~isempty(Y) && isfield(Y.meaning, c.id)
        m = Y.meaning.(c.id);
        switch c.state
            case 'pass'
                meaning = {m.pass_tr, m.pass_en};
            case 'finding'
                meaning = {m.finding_tr, m.finding_en};
                next = {m.next_tr, m.next_en};
        end
    end
    if strcmp(c.state, 'not_evaluated')
        next = say('calcdoc_check_open');
    else
        c = withoutNumbers(c);
    end
    blocks{k} = gbd.report.doc.check(c, 'Meaning', meaning, 'Next', next, 'Cause', cause);
end
end

function c = withoutNumbers(c)
% The check without the reason that only repeats its value and limit
% (gbd.calc.shared.limitReason): the report writes both with their unit.
if ~(isnumeric(c.value) && isscalar(c.value) && isnumeric(c.limit) && isscalar(c.limit))
    return
end
for sense = {'min', 'max'}
    t = gbd.calc.shared.limitReason(c.value, c.limit, c.unit, sense{1});
    if strcmp(c.reason_tr, t{1})
        [c.reason_tr, c.reason_en] = deal('');
    end
end
end

function blocks = actionBlocks(out, S)
% What to do: the warnings, the gravest first, and that nothing needs doing without one.
W = ordered(out.warnings);
if isempty(W)
    blocks = {paragraph('calcdoc_nothing')};
    if ~all(strcmp({out.checks.state}, 'pass'))
        blocks = {paragraph('calcdoc_actions_checks')};
    end
    return
end
C = cell(numel(W), 3);
for k = 1:numel(W)
    w = W(k);
    msg = {w.msg_tr, w.msg_en};
    d = S.inputs(strcmp({S.inputs.id}, w.field));
    field = {'', ''};
    if ~isempty(w.field) && ~isempty(d)
        field = say('calcdoc_field', {d(1).label_tr, d(1).label_en});
    end
    word = {gbd.ui.str(['page_severity_' w.severity], 'tr'), gbd.ui.str(['page_severity_' w.severity], 'en')};
    C(k, :) = {word, {[msg{1} ' ' field{1}], [msg{2} ' ' field{2}]}, {w.action_tr, w.action_en}};
end
key = 'calcdoc_actions';
if all(strcmp({W.severity}, 'info'))
    key = 'calcdoc_actions_info';
end
blocks = {paragraph(key), gbd.report.doc.table(C, columns({'severity', 'text', 10; 'message', 'text', 45; ...
    'action', 'text', 45}))};
end

function blocks = limitBlocks(S, out, Y)
% What the reader must not take as checked: the checks not evaluated, the items covered in
% part or not at all, the limits of the story and the assumptions of the calculator.
blocks = {};
open = out.checks(strcmp({out.checks.state}, 'not_evaluated'));
if ~isempty(open)
    t = say('calcdoc_open', labels(open));
    blocks{end + 1} = gbd.report.doc.text(t{:});
end
K = S.coverage;
left = [K(strcmp({K.state}, 'unsupported')), K(strcmp({K.state}, 'partial'))];
if ~isempty(left)
    C = cell(numel(left), 3);
    for k = 1:numel(left)
        C(k, :) = {{left(k).item_tr, left(k).item_en}, say(['calcdoc_covered_' left(k).state]), ...
            {left(k).reason_tr, left(k).reason_en}};
    end
    blocks{end + 1} = paragraph('calcdoc_limits');
    blocks{end + 1} = gbd.report.doc.table(C, columns({'item', 'text', 34; 'state', 'text', 16; 'why', 'text', 50}));
end
if ~isempty(Y) && ~isempty(Y.limits_tr)
    blocks{end + 1} = gbd.report.doc.text(Y.limits_tr, Y.limits_en);
end
blocks{end + 1} = heading('calcdoc_scope');
blocks{end + 1} = gbd.report.doc.text(S.panels.scope_tr, S.panels.scope_en);
done = K(strcmp({K.state}, 'supported'));
if ~isempty(done)
    blocks{end + 1} = heading('calcdoc_covered');
    blocks{end + 1} = gbd.report.doc.text({done.item_tr}, {done.item_en});
end
end

function blocks = sourceBlocks(S, cited)
% The documents of the formulas by number, then the sources of the values.
blocks = {};
if ~isempty(cited)
    blocks{end + 1} = paragraph('calcdoc_cited');
    list = @(j) arrayfun(@(k) sprintf('[%d] %s', k, cited{k}{j}), 1:numel(cited), 'UniformOutput', false);
    blocks{end + 1} = gbd.report.doc.text(list(1), list(2));
    blocks{end + 1} = heading('calcdoc_sources_values');
end
blocks{end + 1} = gbd.report.doc.text(S.panels.sources_tr, S.panels.sources_en);
end

function blocks = detailBlocks(entry, S)
% What each input is and how its value is chosen. A sentence that stands under several
% inputs is said once, above the table.
D = reshape(S.inputs, 1, []);
texts = cell(numel(D), 2);
langs = {'tr', 'en'};
for j = 1:2
    for k = 1:numel(D)
        help = gbd.calc.helpText(entry.id, D(k), langs{j});
        texts{k, j} = strtrim([help ' ' D(k).(['source_' langs{j}])]);
    end
end
[texts(:, 1), often{1}] = saidOnce(texts(:, 1), 'tr');
[texts(:, 2), often{2}] = saidOnce(texts(:, 2), 'en');
kept = ~all(cellfun(@isempty, texts), 2);
blocks = {heading('calcdoc_details'), paragraph('calcdoc_details_note')};
if ~all(cellfun(@isempty, often))
    fill = @(s) regexprep(s, '^$', '–');
    t = say('calcdoc_details_often', cellfun(fill, often, 'UniformOutput', false));
    blocks{end + 1} = gbd.report.doc.text(t{:});
end
if any(kept)
    C = arrayfun(@(k) {{D(k).label_tr, D(k).label_en}, D(k).symbol, texts(k, :)}, find(kept).', 'UniformOutput', false);
    blocks{end + 1} = gbd.report.doc.table(vertcat(C{:}), columns({'input', 'text', 26; 'symbol', 'symbol', 9; ...
        'how', 'text', 65}));
end
end

function [texts, often] = saidOnce(texts, lang)
% The texts without the sentences that stand in three of them or more, and those sentences.
% The notes on the sample value and on the range, which every calculator has, are said in
% the words of the report (calcdoc_details_note) and left out here.
own = gbd.ui.str(lang);
ids = fieldnames(own);
own = struct2cell(rmfield(own, ids(~endsWith(ids, '_src_range'))));
for note = unique([reshape(own, 1, []), {gbd.ui.str('calcdoc_sample', lang)}])
    texts = strtrim(regexprep(strrep(texts, note{1}, ''), '\s+', ' '));
end
parts = cellfun(@sentences, texts, 'UniformOutput', false);
[names, ~, k] = unique([parts{:}], 'stable');
often = names(accumarray(k(:), 1).' >= 3);
for i = 1:numel(texts)
    texts{i} = strjoin(parts{i}(~ismember(parts{i}, often)), ' ');
end
often = strjoin(often, ' ');
end

function p = sentences(t)
% The sentences of a text.
p = regexp(strtrim(char(t)), '(?<=[^\s.]{2}[.?!])\s+(?=[A-ZÇĞİÖŞÜ])', 'split');
p = reshape(p(~cellfun(@isempty, p)), 1, []);
end

function blocks = termBlocks(B)
% The terms of the glossary (data/terms.csv) that the report uses, each with its
% explanation, except those the report itself explains in the same words.
T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'terms.csv'), {});
T = T(strlength(T.explain_tr) > 0 & ~ismissing(T.explain_tr), :);
langs = {'tr', 'en'};
hit = false(height(T), 2);
said = false(height(T), 2);
for j = 1:2
    text = plainText(B, langs{j});
    low = lowered(text, langs{j});
    begins = [true, ~ismember(low(1:end - 1), ['a':'z', 'çğıöşü'])];    % where a word may begin
    terms = lowered(cellstr(T.(langs{j})), langs{j});
    explain = cellstr(T.(['explain_' langs{j}]));
    for k = reshape(find(all(hit(:, 1:j - 1), 2)), 1, [])
        hit(k, j) = any(begins(strfind(low, terms{k})));
        said(k, j) = hit(k, j) && contains(text, explain{k});
    end
end
T = T(all(hit, 2) & ~all(said, 2), :);
blocks = {};
if ~isempty(T)
    item = @(lang) cellfun(@(a, b) [gbd.ui.upperFirst(a, lang) ': ' b], cellstr(T.(lang)), ...
        cellstr(T.(['explain_' lang])), 'UniformOutput', false).';
    blocks = {heading('calcdoc_terms'), gbd.report.doc.text(item('tr'), item('en'))};
end
end

function s = plainText(B, lang)
% The words of a report in lang: its texts, tables, checks and the titles of its drawings.
blocks = [B.lead, B.sections.blocks, B.appendix];
c = cell(1, numel(blocks));
for k = 1:numel(blocks)
    c{k} = strjoin(wordsOf(blocks{k}, lang), ' ');
end
s = strjoin(c, ' ');
end

function c = wordsOf(x, lang)
% The texts of a value in lang: the fields that end in the language, the cells of a table
% with a pair {tr, en}.
c = {};
if isstruct(x)
    for f = reshape(fieldnames(x), 1, [])
        v = x.(f{1});
        if endsWith(f{1}, ['_' lang])
            c = [c, reshape(cellstr(v), 1, [])]; %#ok<AGROW>
        elseif isstruct(v) && isscalar(v)
            c = [c, wordsOf(v, lang)]; %#ok<AGROW>
        elseif strcmp(f{1}, 'data') && iscell(v)
            pair = v(cellfun(@(p) iscellstr(p) && numel(p) == 2, v));
            c = [c, reshape(cellfun(@(p) p{1 + strcmp(lang, 'en')}, pair, 'UniformOutput', false), 1, [])]; %#ok<AGROW>
        end
    end
end
end

function s = lowered(s, lang)
if strcmp(lang, 'tr')
    s = strrep(strrep(s, 'İ', 'i'), 'I', 'ı');
end
s = lower(s);
end

% ---------------------------------------------------------------- helpers

function V = rowValues(R)
V = cell(numel(R), 5);
for k = 1:numel(R)
    V(k, :) = {R(k).symbol, R(k).value, R(k).unit, R(k).label_tr, R(k).label_en};
end
end

function V = inputValues(S, in)
V = cell(0, 5);
for d = reshape(S.inputs(strcmp({S.inputs.type}, 'number')), 1, [])
    V(end + 1, :) = {d.symbol, in.(d.id), d.unit, d.label_tr, d.label_en}; %#ok<AGROW>
end
end

function W = ordered(W)
% The warnings with the errors first and the notes last.
W = reshape(W, 1, []);
if isempty(W)
    return
end
[~, rank] = ismember({W.severity}, {'error', 'warning', 'info'});
[~, k] = sort(rank);
W = W(k);
end

function W = columns(C)
% The columns {id, type, width; ...} of a table, their headings calcdoc_col_<id>.
name = @(lang) cellfun(@(id) gbd.ui.str(['calcdoc_col_' id], lang), C(:, 1).', 'UniformOutput', false);
W = struct('id', C(:, 1).', 'label_tr', name('tr'), 'label_en', name('en'), 'type', C(:, 2).', 'width', C(:, 3).');
end

function t = labels(L)
% The labels of a list in both languages, each in its own quotes.
t = {strjoin(strcat('“', {L.label_tr}, '”'), ', '), strjoin(strcat('“', {L.label_en}, '”'), ', ')};
end

function b = paragraph(key)
t = say(key);
b = gbd.report.doc.text(t{:});
end

function b = heading(key)
t = say(key);
b = gbd.report.doc.text(t{:}, 'Style', 'heading');
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
