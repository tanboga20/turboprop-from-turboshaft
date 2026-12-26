function [html, missing] = blockHtml(text, ctx)
%BLOCKHTML A placeholder that stands alone on its line, as HTML.
%   [html, missing] = blockHtml(text, ctx) for {{inputs}}, {{given}}, {{results}},
%   {{drawing}}, {{panel}}, {{coverage}}, {{formula}}, {{messages}}, {{shot}}, {{ansys}},
%   {{changelog}}, {{glossary}}, {{symbols}} and {{sources}} (manual/README.md); text is the
%   placeholder without its braces, ctx the context of gbman.render. missing names a
%   screenshot without an image ({} otherwise). Error gbman:placeholder when an argument
%   is missing, unknown or one too many.

missing = {};
arg = strsplit(strtrim(text));
name = arg{1};
arg = arg(2:end);
W = ctx.words;
switch name
    case 'inputs'
        count(1, 1);
        if strcmp(arg{1}, 'design.engine')
            html = parameterTable(ctx);
        else
            html = inputTable(calculator(arg{1}).spec, ctx);
        end
    case 'given'
        count(1, 1);
        html = givenTable(gbman.example(ctx.chapter, arg{1}, ctx.root), ctx);
    case 'results'
        count(1, 3);
        parts = {'headline', 'rows', 'checks', 'warnings'};
        show = parts;
        if numel(arg) > 1 && any(strcmp(arg{end}, parts))
            show = arg(end);
            arg(end) = [];
        end
        html = resultHtml(exampleOf(arg), show, ctx);
    case 'drawing'
        count(2, 3);
        k = str2double(arg{end});
        E = exampleOf(arg(1:end - 1));
        if ~any(k == 1:numel(E.out.figures))
            error('gbman:placeholder', 'the result has the drawings 1 to %d, not %s', numel(E.out.figures), arg{end});
        end
        html = drawingHtml(E.out.figures{k}, ctx);
    case 'panel'
        count(2, 2);
        S = calculator(arg{1}).spec;
        if ~isfield(S.panels, [arg{2} '_' ctx.lang])
            error('gbman:placeholder', 'a panel is howto, sources, formulas or scope, not %s', arg{2});
        end
        items = S.panels.([arg{2} '_' ctx.lang]);
        if strcmp(arg{2}, 'formulas')
            html = cellfun(@(s) formulaHtml(s, ctx), items, 'UniformOutput', false);
            html = [html{:}];
        else
            html = cellfun(@(s) sprintf('<li>%s</li>\n', gbd.ui.prose(s, 'html')), items, 'UniformOutput', false);
            html = sprintf('<ul>\n%s</ul>\n', [html{:}]);
        end
    case 'coverage'
        count(1, 1);
        if strcmp(arg{1}, 'design')
            html = coverageTable(gbd.report.designCoverage(), ctx);
        else
            html = coverageTable(calculator(arg{1}).spec.coverage, ctx);
        end
    case 'formula'
        count(1, 2);
        run = extractBefore([arg{1} '.'], '.');
        if ~any(strcmp(run, gbman.design()))
            error('gbman:placeholder', 'no design run is named %s', run);
        end
        if ~ctx.runs && ~any(strcmp(run, {'study', 'fixed'}))
            html = '';
            return
        end
        [e, rest] = traceEntry(gbman.design(run), extractAfter(arg{1}, [run '.']));
        if isempty(e) || ~isempty(rest) || isempty(e.formula_tex)
            error('gbman:placeholder', 'the trace has no entry %s with a formula', arg{1});
        end
        tex = e.formula_tex;
        if numel(arg) > 1
            tex = partsOf(tex, arg{2});
        end
        html = formulaHtml(tex, ctx);
    case 'messages'
        count(1, 1);
        html = messageTable(arg{1}, ctx);
    case 'shot'
        count(1, 1);
        [html, missing] = shotHtml(arg{1}, ctx);
    case 'ansys'
        count(1, 1);
        html = ansysHtml(arg{1}, ctx);
    case 'changelog'
        count(0, 0);
        T = gbd.lib.readLibrary(fullfile(manualFolder(), '..', 'data', 'changelog.csv'), {});
        html = '';
        for k = height(T):-1:1
            html = [html sprintf('<p class="version"><strong>%s</strong> %s</p>\n', gbd.ui.esc(char(T.version(k))), ...
                gbd.ui.esc(char(T.(ctx.lang)(k))))]; %#ok<AGROW>
        end
    case 'glossary'
        count(0, 0);
        html = gbd.terms.html(gbd.terms.search('', ctx.lang), ctx.lang);
    case 'symbols'
        count(0, 0);
        html = symbolTable(ctx);
    case 'sources'
        count(0, 0);
        html = sourceTable(ctx);
end

    function count(lo, hi)
        if numel(arg) < lo || numel(arg) > hi
            error('gbman:placeholder', '{{%s}} takes %d to %d arguments, not %d', name, lo, hi, numel(arg));
        end
    end

    function E = exampleOf(a)
        % The example a placeholder names after its tool; the default inputs without one.
        calculator(a{1});
        if isscalar(a)
            a{2} = 'default';
        end
        E = gbman.example(strrep(a{1}, '.', '_'), a{2}, ctx.root);
    end

    function E = calculator(id)
        % The calculator id with its default inputs.
        T = gbd.tools.catalog();
        e = T(strcmp({T.id}, id));
        if isempty(e) || isempty(e.calc)
            error('gbman:placeholder', ['%s is no calculator of the app; on a page of its own ' ...
                'the controls are named with {{ui ...}}'], id);
        end
        E = struct('entry', e, 'spec', e.calc());
    end

    function s = drawingHtml(draw, c)
        % A drawing of a result with the caption it gives.
        if ~c.draw
            s = sprintf('<div class="figure"></div>\n');
            return
        end
        fig = figure('Visible', 'off', 'Units', 'pixels', 'Position', [0 0 900 520], 'Color', 'w', ...
            'HandleVisibility', 'off');
        closer = onCleanup(@() close(fig));
        file = [tempname '.png'];
        caption = draw(axes('Parent', fig), c.lang);
        exportgraphics(fig, file, 'Resolution', 150);
        s = sprintf('<div class="figure drawing"><img src="%s" alt=""><p>%s</p></div>\n', dataUri(file), ...
            gbd.ui.prose(caption, 'html'));
        delete(file);
    end
end

% ---------------------------------------------------------------- inputs

function html = inputTable(S, ctx)
% The inputs of a calculator by section: name, symbol, unit, range and default, and under
% each its choices and where its value comes from. What the inputs have in common is said
% once below the table.
[W, T] = deal(ctx.words, ctx.texts);
rows = cell(0, 5);
section = '';
inputs = reshape(S.inputs, 1, []);
[own, letter, common] = commonNotes(inputs, ctx);
for k = 1:numel(inputs)
    d = inputs(k);
    if ~strcmp(d.(['section_' ctx.lang]), section)
        section = d.(['section_' ctx.lang]);
        rows(end + 1, 1) = {['\group' gbd.ui.esc(section)]}; %#ok<AGROW>
    end
    under = gbd.ui.prose(own{k}, 'html');
    range = '–';
    if strcmp(d.type, 'choice')
        names = cellfun(@(v) W.(['choice_' d.id '_' v]), d.choices, 'UniformOutput', false);
        under = [choices(names, T) under]; %#ok<AGROW>
    elseif strcmp(d.type, 'table')
        under = [innerTable(d.default, ctx) under]; %#ok<AGROW>
    else
        whole = isfield(d, 'integer') && d.integer;
        range = rangeText(d.lo, d.hi, whole, ctx);
    end
    default = '–';
    if ~strcmp(d.type, 'table')
        default = valueOf(d, d.default, ctx);
    end
    rows(end + 1, :) = {[gbd.ui.esc(d.(['label_' ctx.lang])) letter{k}], gbd.ui.symbolHtml(d.symbol), ...
        gbd.ui.esc(d.unit), range, default}; %#ok<AGROW>
    if ~isempty(under)
        rows(end + 1, 1) = {['\under' under]}; %#ok<AGROW>
    end
end
html = [tableHtml(inputHeads(W, T), rows, [false false false true true], 'inputs') common];
end

function [own, letter, common] = commonNotes(inputs, ctx)
% What the texts under the inputs of a calculator have in common. own is the text of each
% input without it, letter the mark that leads from its name to the note below the table
% ('' for none), common those notes as HTML:
%   - a text that MANY inputs or more have word for word stands there once, with a letter;
%   - so does the sentence on the ranges, the row <calculator>_src_range of the dictionary.
%     It needs no letter: it holds for every range but those a row explains itself.
MANY = 3;
own = strtrim({inputs.(['source_' ctx.lang])});
names = fieldnames(ctx.words);
names = names(endsWith(names, '_src_range'));
sentences = unique(cellfun(@(f) ctx.words.(f), names, 'UniformOutput', false));
ranged = false(size(own));
said = '';
for s = reshape(sentences, 1, [])
    has = endsWith(own, s{1});
    if any(has)
        own(has) = strtrim(extractBefore(own(has), strlength(own(has)) - strlength(s{1}) + 1));
        ranged = ranged | has;
        said = strtrim([said ' ' s{1}]);
    end
end
if any(ranged) && any(~ranged & strcmp({inputs.type}, 'number'))
    said = [said ' ' ctx.texts.range_own];
end
letter = repmat({''}, size(own));
common = '';
next = 'a';
for t = unique(own, 'stable')
    same = strcmp(own, t{1});
    if nnz(same) >= MANY && ~isempty(t{1})
        letter(same) = {sprintf('<sup>%s</sup>', next)};
        own(same) = {''};
        common = [common sprintf('<p><sup>%s</sup> %s</p>\n', next, gbd.ui.prose(t{1}, 'html'))]; %#ok<AGROW>
        next = char(next + 1);
    end
end
if ~isempty(said)
    common = [common sprintf('<p>%s</p>\n', gbd.ui.prose(said, 'html'))];
end
if ~isempty(common)
    common = sprintf('<div class="notes">\n%s</div>\n', common);
end
end

function html = parameterTable(ctx)
% The inputs of the three steps of a design with their help texts, and after those of each
% step the values the app derives from them, with their formulas.
[W, T] = deal(ctx.words, ctx.texts);
defs = gbd.params.definitions();
unused = gbd.arch.unusedInputs();
rows = cell(0, 5);
derived = strcmp({defs.kind}, 'derived');
[~, order] = sortrows([[defs.step].', derived.']);
group = '';
for d = defs(order)
    title = W.(sprintf('ui_step%d', d.step));
    isDerived = strcmp(d.kind, 'derived');
    if isDerived
        title = sprintf('%s: %s', title, T.derived);
    end
    if ~strcmp(title, group)
        group = title;
        rows(end + 1, 1) = {['\group' gbd.ui.esc(title)]}; %#ok<AGROW>
    end
    under = '';
    range = '–';
    default = '–';
    if ~isDerived
        default = valueOf(d, d.default, ctx);
    end
    if strcmp(d.type, 'choice')
        names = cellfun(@(v) gbd.ui.choiceName(d.id, v, ctx.lang), d.choices, 'UniformOutput', false);
        under = choices(names, T);
    elseif isDerived
        under = gbd.ui.prose(gbd.ui.texText(d.formula_tex, ctx.lang), 'html');
    else
        range = rangeText(d.lo, d.hi, false, ctx);
    end
    if isfield(W, ['help_' d.id])
        under = [under gbd.ui.prose(W.(['help_' d.id]), 'html') ' ']; %#ok<AGROW>
    end
    if any(strcmp(d.id, unused))
        under = [under gbd.ui.esc(W.ui_tip_unused)]; %#ok<AGROW>
    end
    sym = gbd.ui.symbolHtml(d.id);
    label = gbd.ui.symbolHtml(d.id, ctx.lang);              % 'Kalkış gücü (P<sub>TO</sub>)'
    if ~isempty(sym)
        label = label(1:end - numel(sym) - 3);              % the symbol has its own column
    end
    rows(end + 1, :) = {label, sym, gbd.ui.esc(d.unit), range, default}; %#ok<AGROW>
    if ~isempty(under)
        rows(end + 1, 1) = {['\under' under]}; %#ok<AGROW>
    end
end
html = tableHtml(inputHeads(W, T), rows, [false false false true true], 'inputs');
end

function h = inputHeads(W, T)
h = cellfun(@gbd.ui.esc, {W.export_col_input, W.export_col_symbol, W.page_col_unit, T.col_range, ...
    T.col_default}, 'UniformOutput', false);
end

function s = choices(names, T)
s = sprintf('<b>%s:</b> %s.<br>', gbd.ui.esc(T.choices), gbd.ui.esc(strjoin(names, '; ')));
end

function s = innerTable(t, ctx)
% The value of a table input as a small table: its columns with their units, its rows but
% for the empty ones. A table of more columns than a page holds is set in parts under each
% other, each with the first column; one table wider than the page makes Edge print the
% whole manual smaller.
WIDEST = 8;
labels = t.Properties.CustomProperties.(['label_' ctx.lang]);
heads = cell(1, width(t));
for j = 1:width(t)
    heads{j} = gbd.ui.esc(labels{j});
    if ~any(strcmp(t.Properties.VariableUnits{j}, {'', '–', '-'}))
        heads{j} = gbd.ui.esc(sprintf('%s [%s]', labels{j}, t.Properties.VariableUnits{j}));
    end
end
rows = cellsOf(t, ctx);
right = varfun(@isnumeric, t, 'OutputFormat', 'uniform');
m = width(t) - 1;
parts = max(1, ceil(m / (WIDEST - 1)));
last = round((0:parts) * m / parts) + 1;
s = '';
for k = 1:parts
    c = [1, last(k) + 1:last(k + 1)];
    s = [s tableHtml(heads(c), rows(:, c), right(c), 'inner')]; %#ok<AGROW>
end
end

function c = cellsOf(t, ctx)
% The rows of a table input as text, a cell without a value as '–', without the rows that
% hold none. A word of a column of words reads as the page shows it (gbd.ui.columnWords). Of a
% long table the first rows stand for all, with '…' under them.
[LONG, FIRST] = deal(15, 8);
c = cell(size(t));
empty = false(size(t));
for j = 1:width(t)
    x = t{:, j};
    if isnumeric(x)
        empty(:, j) = isnan(x);
        c(:, j) = arrayfun(@(v) gbd.ui.esc(gbd.ui.fmt(v, ctx.lang)), x, 'UniformOutput', false);
    else
        x = fillmissing(string(x), 'constant', "");
        empty(:, j) = strlength(strtrim(x)) == 0;
        if isprop(t.Properties.CustomProperties, 'words')
            [labels, values] = gbd.ui.columnWords(t, j, ctx.lang);
            [known, k] = ismember(x, string(values));
            x(known) = string(labels(k(known)));
        end
        c(:, j) = arrayfun(@(v) gbd.ui.esc(char(v)), x, 'UniformOutput', false);
    end
end
c(empty) = {'–'};
c = c(~all(empty, 2), :);
if size(c, 1) > LONG
    c = [c(1:FIRST, :); repmat({'…'}, 1, size(c, 2))];
end
end

function s = rangeText(lo, hi, whole, ctx)
% A range as the tooltip of the app gives it; '–' for none.
s = '–';
if ~isempty(lo) && ~isempty(hi)
    s = sprintf('%s – %s', gbd.ui.fmt(lo, ctx.lang), gbd.ui.fmt(hi, ctx.lang));
    if whole
        s = sprintf('%s (%s)', s, gbd.ui.esc(ctx.texts.whole));
    end
end
end

function s = valueOf(d, v, ctx)
% A value of an input: a number or the name of a choice.
if isempty(v) || (isnumeric(v) && all(isnan(v)))
    s = gbd.ui.esc(ctx.words.flat_not_given);
elseif strcmp(d.type, 'choice')
    if isfield(ctx.words, ['choice_' d.id '_' char(v)])
        s = gbd.ui.esc(ctx.words.(['choice_' d.id '_' char(v)]));
    else
        s = gbd.ui.esc(gbd.ui.choiceName(d.id, char(v), ctx.lang));
    end
else
    s = gbd.ui.esc(gbd.ui.fmt(v, ctx.lang));
end
end

function html = givenTable(E, ctx)
% The inputs an example changes, with their values; a table input with its columns under it.
W = ctx.words;
rows = cell(0, 4);
for id = E.changed
    d = E.spec.inputs(strcmp({E.spec.inputs.id}, id{1}));
    v = E.in.(d.id);
    [value, unit] = deal('', '');
    if ~istable(v)
        [value, unit] = deal(valueOf(d, v, ctx), gbd.ui.esc(d.unit));
    end
    rows(end + 1, :) = {gbd.ui.esc(d.(['label_' ctx.lang])), gbd.ui.symbolHtml(d.symbol), value, unit}; %#ok<AGROW>
    if istable(v)
        rows(end + 1, 1) = {['\under' innerTable(v, ctx)]}; %#ok<AGROW>
    end
end
heads = cellfun(@gbd.ui.esc, {W.export_col_input, W.export_col_symbol, W.page_col_value, W.page_col_unit}, ...
    'UniformOutput', false);
html = tableHtml(heads, rows, [false false true false], 'given');
end

% ---------------------------------------------------------------- results

function html = resultHtml(E, show, ctx)
% The parts show of the result of an example.
[W, lang, out] = deal(ctx.words, ctx.lang, E.out);
[cause, value] = gbd.ui.resultCause(out, lang);
esc = @gbd.ui.esc;
num = @(x) numberText(x, lang, cause);
html = '';
if any(strcmp(show, 'headline'))
    h = out.headline;
    line = sprintf('%s: <strong>%s</strong>', esc(h.(['label_' lang])), esc(value));
    if isfield(h, 'line_tr')
        line = sprintf('<strong>%s</strong>', esc(h.(['line_' lang])));   % its own sentence
    end
    html = [html sprintf('<div class="result %s"><p>%s · %s</p><p>%s</p></div>\n', ...
        strrep(h.state, '_', ''), line, esc(W.(['page_state_' h.state])), ...
        gbd.ui.prose(out.(['summary_' lang]), 'html'))];
end
if any(strcmp(show, 'rows'))
    rows = cell(numel(out.rows), 5);
    for k = 1:numel(out.rows)
        r = out.rows(k);
        rows(k, :) = {esc(r.(['label_' lang])), gbd.ui.symbolHtml(r.symbol), num(r.value), esc(r.unit), ...
            gbd.ui.prose(r.(['method_' lang]), 'html')};
    end
    heads = {W.page_col_quantity, W.export_col_symbol, W.page_col_value, W.page_col_unit, W.page_col_method};
    html = [html tableHtml(cellfun(esc, heads, 'UniformOutput', false), rows, [false false true false false], 'results')];
end
if any(strcmp(show, 'checks')) && ~isempty(out.checks)
    rows = cell(0, 5);
    for c = reshape(out.checks, 1, [])
        rows(end + 1, :) = {esc(c.(['label_' lang])), sprintf('<span class="%s">%s</span>', ...
            strrep(c.state, '_', ''), esc(W.(['page_state_' c.state]))), num(c.value), num(c.limit), esc(c.unit)}; %#ok<AGROW>
        if ~isempty(strtrim(c.(['reason_' lang])))
            rows(end + 1, 1) = {['\under' gbd.ui.prose(c.(['reason_' lang]), 'html')]}; %#ok<AGROW>
        end
    end
    heads = {W.page_col_check, W.page_col_state, W.page_col_value, W.page_col_limit, W.page_col_unit};
    html = [html tableHtml(cellfun(esc, heads, 'UniformOutput', false), rows, [false false true true false], 'checks')];
end
if any(strcmp(show, 'warnings')) && ~isempty(out.warnings)
    rows = cell(numel(out.warnings), 3);
    for k = 1:numel(out.warnings)
        w = out.warnings(k);
        rows(k, :) = {esc(W.(['page_severity_' w.severity])), gbd.ui.prose(w.(['msg_' lang]), 'html'), ...
            gbd.ui.prose(w.(['action_' lang]), 'html')};
    end
    heads = {W.page_col_severity, W.page_col_message, W.page_col_action};
    html = [html tableHtml(cellfun(esc, heads, 'UniformOutput', false), rows, false(1, 3), 'messages')];
end
end

function s = numberText(x, lang, cause)
if isempty(x) || all(isnan(x))
    s = '—';
else
    s = gbd.ui.esc(gbd.ui.valueText(x, lang, 'Cause', cause));
end
end

function html = coverageTable(K, ctx)
W = ctx.words;
rows = cell(numel(K), 3);
for k = 1:numel(K)
    rows(k, :) = {gbd.ui.prose(K(k).(['item_' ctx.lang]), 'html'), sprintf('<span class="%s">%s</span>', K(k).state, ...
        gbd.ui.esc(W.(['page_coverage_' K(k).state]))), gbd.ui.prose(K(k).(['reason_' ctx.lang]), 'html')};
end
heads = cellfun(@gbd.ui.esc, {W.page_col_item, W.page_col_state, W.page_col_why}, 'UniformOutput', false);
html = tableHtml(heads, rows, false(1, 3), 'coverage');
end

% ---------------------------------------------------------------- formulas, messages, shots

function tex = partsOf(tex, which)
% The parts of a formula between its \quad and \qquad outside braces: 'k', or 'from-to' for
% those from one to the other, a \quad between them.
depth = cumsum((tex == '{') - (tex == '}'));
[from, to] = regexp(tex, '\\q?quad(?![a-zA-Z])');
top = depth(from) == 0;
edges = [0, reshape([from(top); to(top)], 1, []), numel(tex) + 1];
parts = arrayfun(@(k) strtrim(tex(edges(2 * k - 1) + 1:edges(2 * k) - 1)), 1:numel(edges) / 2, 'UniformOutput', false);
ends = str2double(strsplit(which, '-'));
if isempty(regexp(which, '^\d+(-\d+)?$', 'once')) || ends(1) < 1 || ends(end) > numel(parts) || ends(1) > ends(end)
    error('gbman:placeholder', 'the formula has the parts 1 to %d, not %s', numel(parts), which);
end
parts = parts(ends(1):ends(end));
parts{end} = regexprep(parts{end}, ',$', '');           % the comma before the next part
tex = parts{1};
for k = 2:numel(parts)
    tex = [tex '\quad ' parts{k}]; %#ok<AGROW>
end
end

function html = messageTable(name, ctx)
% The messages of a file of the dictionary, <name>_..._msg, with what to do about each,
% the rows <name>_..._action and their variants (..._action_...).
file = fullfile(manualFolder(), '..', 'data', 'strings', [name '.csv']);
if ~isfile(file)
    error('gbman:placeholder', 'data/strings has no file %s.csv', name);
end
ids = cellstr(gbd.lib.readLibrary(file, {}).id);
msg = ids(endsWith(ids, '_msg'));
if isempty(msg)
    error('gbman:placeholder', 'data/strings/%s.csv holds no message (..._msg)', name);
end
rows = cell(numel(msg), 2);
for k = 1:numel(msg)
    stem = [msg{k}(1:end - 3) 'action'];
    act = ids(strcmp(ids, stem) | startsWith(ids, [stem '_']));
    rows{k, 1} = uiHtml(msg{k}, ctx);
    rows{k, 2} = strjoin(cellfun(@(a) uiHtml(a, ctx), act, 'UniformOutput', false), '<br>');
end
heads = {gbd.ui.esc(ctx.words.page_col_message), gbd.ui.esc(ctx.words.page_col_action)};
html = tableHtml(heads, rows, false(1, 2), 'messages');
end

function html = ansysHtml(name, ctx)
% A picture of docs/images with its caption, or a table of the comparison with ANSYS.
if any(strcmp(name, {'housing', 'assembly'}))
    image = fullfile(manualFolder(), '..', 'docs', 'images', ['ansys_' name '.png']);
    html = sprintf('<div class="figure drawing"><img src="%s" alt=""><p>%s</p></div>\n', dataUri(image), ...
        gbd.ui.prose(ctx.texts.(['ansys_picture_' name]), 'html'));
    return
end
[heads, rows] = gbman.ansys(name, ctx.lang, ctx.root);
html = tableHtml(cellfun(@gbd.ui.esc, heads, 'UniformOutput', false), ...
    cellfun(@gbd.ui.esc, rows, 'UniformOutput', false), [false false true true false], 'typed');
end

function [html, missing] = shotHtml(name, ctx)
% A screenshot with its number and caption; a framed line while it has no image.
missing = {};
file = fullfile(ctx.root, 'shots', [ctx.chapter '.csv']);
T = table(strings(0, 1), 'VariableNames', {'shot'});
if isfile(file)
    T = gbd.lib.readLibrary(file, {});
end
k = find(T.shot == name);
if ~isscalar(k)
    error('gbman:placeholder', 'shots/%s.csv has no single row %s', ctx.chapter, name);
end
caption = char(T.(['caption_' ctx.lang])(k));
image = fullfile(ctx.shots, [name '.png']);
if ~isempty(ctx.shots) && isfile(image)
    picture = sprintf('<img src="%s" alt="">', dataUri(image));
else
    missing = {name};
    picture = sprintf('<div class="noimage">%s</div>', gbd.ui.esc(ctx.texts.no_image));
end
html = sprintf('<div class="figure shot">%s<p>%s</p></div>\n', picture, gbd.ui.prose(caption, 'html'));
end
