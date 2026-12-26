function [C, name] = calcSheet(entry, S, in, out, lang)
%CALCSHEET The calculation sheet of a calculator as the cells of a worksheet.
%   [C, name] = gbd.report.calcSheet(entry, S, in, out, lang) lays out the calculation of the
%   catalog entry entry (gbd.tools.catalog) with its page definition S (its spec), the
%   inputs in (a struct by input id) and their result out (its compute) in lang, 'tr' or
%   'en', as an n x m cell array, one block after the other with an empty row between:
%     - the title of the tool, the one-line summary and the main result (the word of
%       the main result, its label, value, unit and the word of its state);
%     - Inputs: Input, Symbol, Value, Unit, Source (where such a value comes from, the
%       source of its definition); a choice by the name of its value, a table input
%       with its column headings (with their units) and its rows under its own row;
%     - Results: Quantity, Symbol, Value, Unit, Method, Source;
%     - Checks: Check, State, Value, Limit, Unit, Explanation;
%     - Warnings: Severity, Message, What to do, Field (its label and symbol);
%     - Coverage: Item, State, Reason.
%   Each block has its heading in its first cell and the headings of its columns in the
%   next row. Numbers are number cells (double), a value not known an empty cell ([]),
%   a vector, which no cell holds as a number, text in the number format of lang with
%   up to ten significant digits (gbd.ui.fmt: [1,5 2,25] in Turkish, [1.5 2.25] in
%   English), and an infinite value, which a reader must not see as Inf, text as the page
%   shows it: ∞ with its reason (gbd.ui.valueText; '∞ (yük yok)' when the result's load
%   is zero, out.zero_load, '∞ (sınırsız)' otherwise and for a limit or an input);
%   every other cell is text in lang: the words of the states and severities as the page
%   shows them, a symbol typeset as plain text (\tau_{eq}: τeq). The CSV of the page
%   (gbd.report.writeCalcCsv), its Excel sheet and the sheet of each calculator in the
%   workbook (gbd.report.writeWorkbook) hold these cells.
%   name is the name of the sheet: the title of the tool in lang without the characters
%   a sheet name cannot hold ([ ] : * ? / \), at most 31 characters, with no apostrophe
%   or space at either end; the word export_default_name of the dictionary when
%   nothing is left, and History, the name Excel keeps for itself, as History (2).

lang = checkLang(lang);
T = texts(lang);
cause = gbd.ui.resultCause(out);
blocks = {
    head(entry, out, lang, T, cause)
    inputRows(S, in, lang, T)
    resultRows(out.rows, lang, T, cause)
    checkRows(out.checks, lang, T, cause)
    warningRows(out.warnings, S, lang, T)
    coverageRows(S.coverage, lang, T)
    };
wide = max(cellfun(@(b) max(cellfun(@numel, b)), blocks));
lines = {};
for k = 1:numel(blocks)
    if k > 1
        lines{end + 1} = {}; %#ok<AGROW>      % the empty row between blocks
    end
    lines = [lines, blocks{k}]; %#ok<AGROW>
end
C = cell(numel(lines), wide);
for r = 1:numel(lines)
    C(r, 1:numel(lines{r})) = lines{r};
end
name = sheetName(entry.(['title_' lang]), T);
end

% ---------------------------------------------------------------- blocks

function L = head(entry, out, lang, T, cause)
h = out.headline;
L = {{entry.(['title_' lang])}, {out.(['summary_' lang])}, ...
    {T.export_headline, h.(['label_' lang]), number(h.value, lang, cause), h.unit, gbd.ui.stateWord(h.state, lang)}};
end

function L = inputRows(S, in, lang, T)
L = {{T.page_inputs}, {T.export_col_input, T.export_col_symbol, T.page_col_value, T.page_col_unit, ...
    T.page_col_source}};
for d = reshape(S.inputs, 1, [])
    v = in.(d.id);
    row = {d.(['label_' lang]), gbd.ui.symbolText(d.symbol), [], d.unit, d.(['source_' lang])};
    switch d.type
        case 'number'
            row{3} = number(v, lang);
        case 'choice'
            if ~isempty(v)
                row{3} = gbd.ui.str(['choice_' d.id '_' char(v)], lang);
            end
    end
    L{end + 1} = row; %#ok<AGROW>
    if strcmp(d.type, 'table') && istable(v)
        labels = v.Properties.CustomProperties.(['label_' lang]);
        units = v.Properties.VariableUnits;
        names = cell(1, width(v));
        for j = 1:width(v)
            names{j} = labels{j};
            if numel(units) >= j && ~isempty(units{j})
                names{j} = sprintf('%s (%s)', labels{j}, units{j});
            end
        end
        L{end + 1} = [{[], []}, names]; %#ok<AGROW>
        for i = 1:height(v)
            L{end + 1} = [{[], []}, arrayfun(@(j) tableCell(v, i, j, lang), 1:width(v), 'UniformOutput', false)]; %#ok<AGROW>
        end
    end
end
end

function L = resultRows(R, lang, T, cause)
L = {{T.page_results}, {T.page_col_quantity, T.export_col_symbol, T.page_col_value, T.page_col_unit, ...
    T.page_col_method, T.page_col_source}};
for r = reshape(R, 1, [])
    from = gbd.report.calcSource(r.source);
    L{end + 1} = {r.(['label_' lang]), gbd.ui.symbolText(r.symbol), number(r.value, lang, cause), r.unit, ...
        r.(['method_' lang]), from{1 + strcmp(lang, 'en')}}; %#ok<AGROW>
end
end

function L = checkRows(K, lang, T, cause)
L = {{T.page_checks}, {T.page_col_check, T.page_col_state, T.page_col_value, T.page_col_limit, ...
    T.page_col_unit, T.page_col_reason}};
for c = reshape(K, 1, [])
    L{end + 1} = {c.(['label_' lang]), gbd.ui.stateWord(c.state, lang), number(c.value, lang, cause), number(c.limit, lang), ...
        c.unit, c.(['reason_' lang])}; %#ok<AGROW>
end
end

function L = warningRows(W, S, lang, T)
L = {{T.page_warnings}, {T.page_col_severity, T.page_col_message, T.page_col_action, T.page_col_field}};
for w = reshape(W, 1, [])
    field = '—';
    d = S.inputs(strcmp({S.inputs.id}, w.field));
    if ~isempty(w.field) && ~isempty(d)
        field = d(1).(['label_' lang]);
        sym = gbd.ui.symbolText(d(1).symbol);
        if ~isempty(sym)
            field = sprintf('%s (%s)', field, sym);
        end
    end
    L{end + 1} = {T.(['page_severity_' w.severity]), w.(['msg_' lang]), w.(['action_' lang]), field}; %#ok<AGROW>
end
end

function L = coverageRows(K, lang, T)
L = {{T.page_coverage}, {T.page_col_item, T.page_col_state, T.page_col_why}};
for k = reshape(K, 1, [])
    L{end + 1} = {k.(['item_' lang]), T.(['page_coverage_' k.state]), k.(['reason_' lang])}; %#ok<AGROW>
end
end

% ---------------------------------------------------------------- helpers

function c = tableCell(t, i, j, lang)
% Cell (i, j) of a table input: its word in lang (gbd.ui.cellWord) or its number.
c = gbd.ui.cellWord(t, i, j, lang);
if ~ischar(c)
    c = number(t{i, j}, lang);
elseif isempty(c)
    c = [];
end
end

function c = number(x, lang, cause)
% A value as a number cell; [] when it is not known (empty or NaN); a vector, which no
% cell holds as a number, as text in the number format of lang with up to ten significant
% digits; an infinite value (or a vector with one) as such text, ∞ with its reason read
% with cause ('unbounded' when none is given), as the page shows it.
if nargin < 3
    cause = 'unbounded';
end
if isempty(x) || (isscalar(x) && isnan(x))
    c = [];
elseif any(isinf(x(:)))
    c = gbd.ui.valueText(double(x(:).'), lang, 'Cause', cause, 'Significant', 10);
elseif isscalar(x)
    c = double(x);
else
    c = gbd.ui.fmt(double(x(:).'), lang, 'Significant', 10);
end
end

function name = sheetName(title, T)
% The title as a sheet name: without [ ] : * ? / \, at most 31 characters, no
% apostrophe or space at either end; a word of its own when nothing is left, History
% (which Excel keeps) numbered.
name = regexprep(char(title), '[\[\]:*?/\\]', '');
name = regexprep(name(1:min(end, 31)), '^[\s'']+|[\s'']+$', '');
if isempty(name)
    name = T.export_default_name;
elseif strcmpi(name, 'History')
    name = [name ' (2)'];
end
end
