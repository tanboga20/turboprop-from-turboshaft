function html = calcHtml(entry, S, in, out, lang)
%CALCHTML The calculation sheet of a calculator as one HTML page.
%   html = gbd.report.calcHtml(entry, S, in, out, lang) is the page of the calculation
%   of the catalog entry entry (gbd.tools.catalog) with its page definition S (its
%   spec), the inputs in (a struct by input id) and their result out (its compute), in
%   lang, 'tr' or 'en': a whole UTF-8 HTML document that needs no other file, its
%   drawings and formulas PNG images inside it (data URIs). In this order:
%     - the title of the tool and the one-line summary;
%     - the inputs by section: label, symbol (typeset), value in the number format of
%       lang, unit and where such a value comes from (the source of its definition); a
%       choice by the name of its value, a table input as a table of its own;
%     - the main result: its label, value and unit in the color of its state, and the
%       word of the state;
%     - the results table (quantity, symbol, value, unit, method, source), the checks
%       (state by word and color, value, limit, unit, explanation), the warnings
%       (severity, message, what to do, field) and the coverage (item, state, reason);
%     - the drawings of the result, each under the title it gives, and the formulas,
%       drawn by MATLAB's LaTeX interpreter (gbd.report.texImage) with the decimal mark
%       of lang; a drawing or formula that cannot be drawn is a line saying why;
%     - Where the values come from and Assumptions and scope, the panels of S;
%     - the glossary of the words the page uses (gbd.terms.section).
%   The page holds no date (the images neither: their time and text chunks are left
%   out), so the same calculation gives the same page. An infinite value reads as the
%   page shows it, never Inf: ∞ with its reason (gbd.ui.valueText; '∞ (yük yok)' when
%   the result's load is zero, out.zero_load, '∞ (sınırsız)' otherwise and for a limit
%   or an input). Every text is HTML-escaped;
%   symbols are typeset (gbd.ui.symbolHtml), never shown as ids. The PDF of a tool page
%   is this page printed by Edge (gbd.report.printPdf), and its HTML when there is no
%   Edge. Error gbd:report:lang for a language other than 'tr' and 'en'.

lang = checkLang(lang);
T = texts(lang);
title = entry.(['title_' lang]);
[cause, value] = gbd.ui.resultCause(out, lang);
parts = {
    sprintf('<header>\n<p class="kicker">%s</p>\n<h1>%s</h1>\n<p class="summary">%s</p>\n</header>\n', ...
        esc(T.html_kicker), esc(title), esc(out.(['summary_' lang])))
    inputSection(S, in, lang, T)
    headlineSection(out.headline, value, lang, T)
    tableSection(T.page_results, {T.page_col_quantity, T.export_col_symbol, T.page_col_value, ...
        T.page_col_unit, T.page_col_method, T.page_col_source}, resultRows(out.rows, lang, cause), [0 0 1 0 0 0])
    tableSection(T.page_checks, {T.page_col_check, T.page_col_state, T.page_col_value, T.page_col_limit, ...
        T.page_col_unit, T.page_col_reason}, checkRows(out.checks, lang, T, cause), [0 0 1 1 0 0])
    tableSection(T.page_warnings, {T.page_col_severity, T.page_col_message, T.page_col_action, ...
        T.page_col_field}, warningRows(out.warnings, S, lang, T), [0 0 0 0])
    tableSection(T.page_coverage, {T.page_col_item, T.page_col_state, T.page_col_why}, ...
        coverageRows(S.coverage, lang, T), [0 0 0])
    figureSection(out.figures, lang, T)
    formulaSection(S.panels.(['formulas_' lang]), lang, T)
    listSection(T.page_panel_sources, S.panels.(['sources_' lang]))
    listSection(T.page_panel_scope, S.panels.(['scope_' lang]))
    };
parts{end + 1} = gbd.terms.section([parts{:}], lang, entry.id);
html = [sprintf(['<!DOCTYPE html>\n<html lang="%s">\n<head>\n<meta charset="utf-8">\n' ...
    '<meta name="viewport" content="width=device-width, initial-scale=1">\n<style>\n%s</style>\n' ...
    '<title>%s</title>\n</head>\n<body>\n<main>\n'], lang, [css() gbd.terms.html('css')], esc(title)), [parts{:}], ...
    sprintf('</main>\n</body>\n</html>\n')];
end

% ---------------------------------------------------------------- sections

function s = inputSection(S, in, lang, T)
% The inputs under the heading of their section, in the order of the definition.
rows = {};
section = '';
for d = reshape(S.inputs, 1, [])
    if ~strcmp(d.(['section_' lang]), section)
        section = d.(['section_' lang]);
        rows{end + 1} = sprintf('<tr class="group"><td colspan="5">%s</td></tr>\n', esc(section)); %#ok<AGROW>
    end
    v = in.(d.id);
    cls = 'num';
    switch d.type
        case 'number'
            value = numberHtml(v, lang);
        case 'choice'
            value = '—';
            if ~isempty(v)
                value = esc(gbd.ui.str(['choice_' d.id '_' char(v)], lang));
            end
            cls = '';
        otherwise
            value = innerTable(v, lang);
            cls = '';
    end
    rows{end + 1} = sprintf(['<tr><td>%s</td><td class="sym">%s</td><td class="%s">%s</td>' ...
        '<td class="unit">%s</td><td class="src">%s</td></tr>\n'], esc(d.(['label_' lang])), ...
        gbd.ui.symbolHtml(d.symbol), cls, value, esc(d.unit), esc(d.(['source_' lang]))); %#ok<AGROW>
end
s = sprintf(['<section class="card">\n<h2>%s</h2>\n<table>\n<thead><tr><th>%s</th><th>%s</th>' ...
    '<th class="num">%s</th><th>%s</th><th>%s</th></tr></thead>\n<tbody>\n%s</tbody>\n</table>\n</section>\n'], ...
    esc(T.page_inputs), esc(T.export_col_input), esc(T.export_col_symbol), esc(T.page_col_value), ...
    esc(T.page_col_unit), esc(T.page_col_source), [rows{:}]);
end

function s = innerTable(t, lang)
% A table input: its column headings with their units, its rows of numbers and words.
if ~istable(t)
    s = '—';
    return
end
labels = t.Properties.CustomProperties.(['label_' lang]);
units = t.Properties.VariableUnits;
head = cell(1, width(t));
for j = 1:width(t)
    head{j} = esc(labels{j});
    if numel(units) >= j && ~isempty(units{j})
        head{j} = esc(sprintf('%s (%s)', labels{j}, units{j}));
    end
end
body = cell(1, height(t));
for i = 1:height(t)
    cells = cell(1, width(t));
    for j = 1:width(t)
        word = gbd.ui.cellWord(t, i, j, lang);
        if ischar(word)
            cells{j} = ['<td>' esc(word) '</td>'];
        else
            cells{j} = ['<td class="num">' numberHtml(t{i, j}, lang) '</td>'];
        end
    end
    body{i} = ['<tr>' [cells{:}] '</tr>'];
end
s = ['<table class="inner"><thead><tr><th class="num">' strjoin(head, '</th><th class="num">') ...
    '</th></tr></thead><tbody>' [body{:}] '</tbody></table>'];
end

function s = headlineSection(h, value, lang, T)
% The main result in the color of its state: its label, its value as the page shows it
% (gbd.ui.resultCause: with its unit, ∞ with its reason when it has no bound, the word
% of its state when it has no value), or the sentence it has in their place, and the word of
% its state.
big = sprintf('%s: <strong>%s</strong>', esc(h.(['label_' lang])), esc(value));
if isfield(h, 'line_tr')
    big = sprintf('<strong>%s</strong>', esc(h.(['line_' lang])));
end
word = gbd.ui.stateWord(h.state, lang);
s = sprintf(['<section class="card headline %s">\n<h2>%s</h2>\n<p class="big">%s</p>\n' ...
    '<p class="word">%s</p>\n</section>\n'], stateClass(h.state), esc(T.export_headline), ...
    big, esc(word));
end

function s = tableSection(heading, columns, rows, numeric)
% A section of one table: heading, the column headings (those numeric right-aligned),
% the rows (a dash when there is none).
heads = cell(1, numel(columns));
for j = 1:numel(columns)
    heads{j} = sprintf('<th%s>%s</th>', numClass(numeric(j)), esc(columns{j}));
end
if isempty(rows)
    rows = {sprintf('<tr><td colspan="%d" class="muted">—</td></tr>\n', numel(columns))};
end
s = sprintf('<section class="card">\n<h2>%s</h2>\n<table>\n<thead><tr>%s</tr></thead>\n<tbody>\n%s</tbody>\n</table>\n</section>\n', ...
    esc(heading), [heads{:}], [rows{:}]);
end

function rows = resultRows(R, lang, cause)
rows = cell(1, numel(R));
for k = 1:numel(R)
    r = R(k);
    from = gbd.report.calcSource(r.source);
    rows{k} = sprintf(['<tr><td>%s</td><td class="sym">%s</td><td class="num">%s</td><td class="unit">%s</td>' ...
        '<td>%s</td><td class="src">%s</td></tr>\n'], esc(r.(['label_' lang])), gbd.ui.symbolHtml(r.symbol), ...
        numberHtml(r.value, lang, cause), esc(r.unit), esc(r.(['method_' lang])), esc(from{1 + strcmp(lang, 'en')}));
end
end

function rows = checkRows(K, lang, T, cause)
rows = cell(1, numel(K));
for k = 1:numel(K)
    c = K(k);
    rows{k} = sprintf(['<tr><td>%s</td><td class="%s">%s</td><td class="num">%s</td><td class="num">%s</td>' ...
        '<td class="unit">%s</td><td>%s</td></tr>\n'], esc(c.(['label_' lang])), stateClass(c.state), ...
        esc(gbd.ui.stateWord(c.state, lang)), numberHtml(c.value, lang, cause), numberHtml(c.limit, lang), esc(c.unit), ...
        esc(c.(['reason_' lang])));
end
end

function rows = warningRows(W, S, lang, T)
% The warnings, each with the label and symbol of its field (a dash for none).
rows = cell(1, numel(W));
for k = 1:numel(W)
    w = W(k);
    field = '—';
    d = S.inputs(strcmp({S.inputs.id}, w.field));
    if ~isempty(w.field) && ~isempty(d)
        field = esc(d(1).(['label_' lang]));
        sym = gbd.ui.symbolHtml(d(1).symbol);
        if ~isempty(sym)
            field = sprintf('%s (%s)', field, sym);
        end
    end
    rows{k} = sprintf('<tr><td class="%s">%s</td><td>%s</td><td>%s</td><td>%s</td></tr>\n', w.severity, ...
        esc(T.(['page_severity_' w.severity])), esc(w.(['msg_' lang])), esc(w.(['action_' lang])), field);
end
end

function rows = coverageRows(K, lang, T)
rows = cell(1, numel(K));
for k = 1:numel(K)
    c = K(k);
    rows{k} = sprintf('<tr><td>%s</td><td class="%s">%s</td><td>%s</td></tr>\n', esc(c.(['item_' lang])), ...
        c.state, esc(T.(['page_coverage_' c.state])), esc(c.(['reason_' lang])));
end
end

function s = figureSection(figures, lang, T)
% Each drawing of the result as an image under the title it gives; none, no section.
s = '';
if isempty(figures)
    return
end
items = cell(1, numel(figures));
for k = 1:numel(figures)
    fig = figure('Visible', 'off', 'Units', 'pixels', 'Position', [0 0 900 520], 'Color', 'w', ...
        'HandleVisibility', 'off');
    closer = onCleanup(@() close(fig));
    file = [tempname '.png'];
    remover = onCleanup(@() deleteIfThere(file));
    try
        caption = figures{k}(axes('Parent', fig), lang);
        if strcmp(lang, 'tr')
            gbd.report.doc.commaTicks(fig);
        end
        exportgraphics(fig, file, 'Resolution', 150);
        info = imfinfo(file);
        items{k} = sprintf('<figure>\n<img src="%s" width="%d" alt="">\n<figcaption>%s</figcaption>\n</figure>\n', ...
            gbd.report.pngUri(file), round(info.Width * 96 / 150), esc(caption));
    catch err
        items{k} = sprintf('<p class="error">%s</p>\n', esc(sprintf(T.page_draw_error, err.message)));
    end
    clear closer remover
end
s = sprintf('<section class="card">\n<h2>%s</h2>\n%s</section>\n', esc(T.export_figures), [items{:}]);
end

function s = formulaSection(lines, lang, T)
% The formula lines as images, with the decimal mark of lang; none, no section.
s = '';
if isempty(lines)
    return
end
items = cell(1, numel(lines));
for k = 1:numel(lines)
    file = [tempname '.png'];
    remover = onCleanup(@() deleteIfThere(file));
    try
        gbd.report.texImage(gbd.ui.texLocal(lines{k}, lang), file, 900);
        info = imfinfo(file);
        items{k} = sprintf('<div class="formula"><img src="%s" width="%d" height="%d" alt=""></div>\n', ...
            gbd.report.pngUri(file), round(info.Width / 2), round(info.Height / 2));
    catch err
        items{k} = sprintf('<p class="error">%s</p>\n', esc(sprintf(T.page_formula_error, err.message)));
    end
    clear remover
end
s = sprintf('<section class="card">\n<h2>%s</h2>\n%s</section>\n', esc(T.page_panel_formulas), [items{:}]);
end

function s = listSection(heading, items)
% A panel of the definition: its paragraphs as a list.
li = cellfun(@(p) sprintf('<li>%s</li>\n', esc(p)), items, 'UniformOutput', false);
s = sprintf('<section class="card">\n<h2>%s</h2>\n<ul>\n%s</ul>\n</section>\n', esc(heading), [li{:}]);
end

% ---------------------------------------------------------------- helpers

function s = numberHtml(x, lang, cause)
% A value in the number format of lang, an infinite one as ∞ with its reason read with
% cause ('unbounded' when none is given; gbd.ui.valueText); a dash when it is not known.
if nargin < 3
    cause = 'unbounded';
end
if isempty(x) || all(isnan(x))
    s = '—';
else
    s = esc(gbd.ui.valueText(x, lang, 'Cause', cause));
end
end

function c = stateClass(state)
% The class of a state of a check: its color.
c = strrep(state, '_', '');
end

function c = numClass(isNumeric)
c = '';
if isNumeric
    c = ' class="num"';
end
end

function deleteIfThere(file)
if isfile(file)
    delete(file);
end
end

function s = css()
s = [ ...
    'body{margin:0;background:#f4f6f9;color:#1d2733;font:14px/1.5 "Segoe UI",Arial,sans-serif}' newline ...
    'main{max-width:1000px;margin:0 auto;padding:24px 20px 40px}' newline ...
    '.kicker{margin:0;color:#5b6675;font-size:12.5px}' newline ...
    'h1{margin:2px 0 6px;font-size:24px}h2{margin:0 0 10px;font-size:17px}' newline ...
    '.summary{margin:0;font-size:15px}' newline ...
    '.card{background:#fff;border:1px solid #e3e7ed;border-radius:10px;padding:14px 18px;margin:14px 0}' newline ...
    'table{border-collapse:collapse;width:100%}' newline ...
    'th{text-align:left;font-weight:600;color:#5b6675;border-bottom:1px solid #d5dae1;padding:4px 8px}' newline ...
    'td{padding:4px 8px;border-bottom:1px solid #eef0f3;vertical-align:top}' newline ...
    '.num{text-align:right;white-space:nowrap}td.unit{white-space:nowrap;color:#3b4654}' newline ...
    'td.src,.muted{color:#5b6675}tr.group td{font-weight:600;background:#f7f8fa}' newline ...
    'table.inner{width:auto}table.inner th,table.inner td{padding:2px 8px}' newline ...
    '.headline .big{margin:0;font-size:20px}.headline .word{margin:4px 0 0;font-weight:600}' newline ...
    '.pass{color:#16794a}.finding,.error{color:#b42318}.notevaluated,.warning{color:#9a6700}' newline ...
    '.info{color:#1b3b63}.supported{color:#16794a}.partial{color:#9a6700}.unsupported{color:#b42318}' newline ...
    'figure{margin:8px 0 14px}figcaption{color:#5b6675;font-size:13px}img{max-width:100%;height:auto}' newline ...
    '.formula{margin:6px 0}ul{margin:0;padding-left:22px}li{margin:3px 0}' newline ...
    '@media print{body{background:#fff}main{padding:0}.card{border:none;padding:6px 0;break-inside:avoid}}' newline];
end
