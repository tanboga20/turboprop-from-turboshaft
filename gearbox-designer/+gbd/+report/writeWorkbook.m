function file = writeWorkbook(file, res, calcs, lang, sensitivity, production, steps, failures)
%WRITEWORKBOOK The Excel workbook of a design and of the calculators with a result.
%   file = gbd.report.writeWorkbook(file, res, calcs, lang) writes the .xlsx file (Excel
%   need not be installed: writecell with UseExcel false, through gbd.io.writeAtomic, so
%   an earlier workbook is replaced whole) and returns its path. res is a result of
%   gbd.run, or [] for none; calcs a struct array with the fields entry (the catalog
%   entry of a calculator, gbd.tools.catalog), spec (its page definition), in (its
%   inputs) and out (their result), one per calculator to write, or empty; lang 'tr' or
%   'en'. The sheets, named in lang, in this order:
%     Özet / Summary            the lines of gbd.report.summaryText(res, lang), then the
%                               estimated installed mass under a heading of its own
%                               (gbd.report.massText), and that of the accessory gearbox,
%                               where one was calculated (gbd.agb.massRows)
%     Girdiler / Inputs         the inputs and derived values of the run by input step
%                               (gbd.params.definitions, res.params, res.sources):
%                               label, value, unit and source (a derived value marked
%                               computed with its formula as text, a choice by the name
%                               of its value)
%     Düzenler / Arrangements   the comparison of the architectures, one row each
%                               (gbd.ui.architectureRows: a forced run has its own row
%                               only), its rank, masses and efficiency as numbers
%     Kademeler / Stages        the trace entries stage1 and stage2
%     Miller / Shafts           layout.shafts and layout.critical
%     Rulmanlar / Bearings      layout.bearings
%     Kütle / Mass              the mass of the drawn parts, that of every page, and the step mass
%     Hesap adımları / Calculation steps   one row per trace entry: its place, title, formula as
%                               text (gbd.ui.texText), outputs and reference
%   then one sheet per calculator, the cells of gbd.report.calcSheet. Every text of the
%   design sheets is plain, its symbols in the plain form (gbd.ui.prose: zs, SH,min), and
%   every source and reference reads as the report writes it (sourceText: labels for
%   ids, no code names, the steps by number). A trace entry is
%   shown as its title, then its inputs (quantity, value, unit, source), outputs
%   (quantity, value, unit) and checks (check, value, condition, limit, unit, result),
%   each under its heading. Numbers are number cells (double); a vector, which no cell
%   holds as a number, is text in the number format of lang with up to ten significant
%   digits, as gbd.report.calcSheet writes it. Without a design result each design
%   sheet holds the one line that says so; a sheet whose entries the trace does not
%   hold (a run that stopped before them) the line that says that.
%   file = gbd.report.writeWorkbook(file, res, calcs, lang, sensitivity) adds after the
%   design sheets the sheet Duyarlılık / Sensitivity with the table and notes of a result
%   of gbd.sens.run made from res (gbd.sens.table); any other is left out.
%   file = gbd.report.writeWorkbook(file, res, calcs, lang, sensitivity, production) adds,
%   before the calculators, three sheets of the production plan of the design
%   (gbd.prod.plan): the routes, the inspections and the cost, with the cells of
%   gbd.report.prodSheets and a last line that says where the whole plan is written.
%   Nothing for a plan without parts ([] too).
%   file = gbd.report.writeWorkbook(..., production, steps) adds after them the sheet Parçaların
%   durumu / Status of the parts, the table of what is done for each part (gbd.status.now). Nothing
%   for [].
%   file = gbd.report.writeWorkbook(..., steps, failures) adds the sheet Arıza analizi / Failure
%   analysis, the failures of each part and what prevents them (gbd.failure.now). Nothing for [].
%   A calculator's sheet is named by its title in lang, as gbd.report.calcSheet names
%   it; a name already taken (Excel compares them without case) is numbered ' (2)',
%   ' (3)', ..., cut so that it keeps 31 characters.
%   Error gbd:report:lang for a language other than 'tr' and 'en'; gbd:io:write when
%   the file cannot be written.

lang = checkLang(lang);
T = texts(lang);
file = char(file);
keys = {'export_sheet_summary', 'export_sheet_inputs', 'export_sheet_arch', 'export_sheet_stages', ...
    'export_sheet_shafts', 'export_sheet_bearings', 'export_sheet_mass', 'export_sheet_trace'};
names = cellfun(@(k) T.(k), keys, 'UniformOutput', false);
if isempty(res)
    cells = repmat({{T.export_wb_no_design}}, 1, numel(keys));
else
    cells = {summaryCells(res, lang), inputCells(res, lang, T), archCells(res, lang, T), ...
        entryCells(res, {'stage1', 'stage2'}, lang, T), ...
        entryCells(res, {'layout.shafts', 'layout.critical'}, lang, T), ...
        entryCells(res, {'layout.bearings'}, lang, T), massCells(res, lang, T), ...
        traceCells(res, lang, T)};
end
if nargin > 4 && gbd.sens.isCurrent(sensitivity, res)
    names{end + 1} = T.sensitivity_sheet;
    cells{end + 1} = sensitivityCells(sensitivity, lang);
end
cells = cellfun(@plainCells, cells, 'UniformOutput', false);
if nargin > 5 && ~isempty(res) && isstruct(production) && ~isempty(production.items)
    [names, cells] = productionSheets(production, lang, T, names, cells);
end
if nargin > 6 && ~isempty(steps)
    names{end + 1} = T.statuspage_doc_title;
    cells{end + 1} = gbd.status.cells(steps, lang);
end
if nargin > 7 && ~isempty(failures)
    names{end + 1} = gbd.ui.str('tool_design_failure_title', lang);
    cells{end + 1} = plainCells([{gbd.ui.str('failure_doc_note', lang)}, cell(1, 10); gbd.failure.cells(failures, lang)]);
end
for k = 1:numel(calcs)
    c = calcs(k);
    [cells{end + 1}, name] = gbd.report.calcSheet(c.entry, c.spec, c.in, c.out, lang); %#ok<AGROW>
    names{end + 1} = numbered(name, names); %#ok<AGROW>
end
gbd.io.writeAtomic(file, @(tmp) writeSheets(tmp, names, cells));
end

% ---------------------------------------------------------------- design sheets

function C = summaryCells(res, lang)
lines = splitlines(gbd.report.summaryText(res, lang));
C = reshape(lines, [], 1);
M = gbd.report.massText(res, lang);
if ~isempty(M)
    t = @(id) gbd.ui.str(id, lang);
    note = splitlines([M.short newline M.note]);
    note = reshape(note(~cellfun(@isempty, note)), [], 1);      % a line a cell
    C = [C; {''; t('mass_heading'); [M.row{1} ': ' M.row{2}]}; note; {''; t('mass_methods')}; M.methods'; ...
        {''; t('mass_anchors')}; M.anchors'];
end
[rows, note] = gbd.agb.massRows(res);                             % the accessory gearbox, where there is one
if ~isempty(rows)
    j = 1 + strcmp(lang, 'en');
    lines = cellfun(@(a, b) [a{j} ': ' b{j}], rows(:, 1), rows(:, 2), 'UniformOutput', false);
    C = [C; {''; gbd.ui.str('agb_mass_title', lang)}; lines; note(j)];
end
end

function C = inputCells(res, lang, T)
% The parameters of the run by input step: label, value, unit, source.
P = res.params;
if ~isstruct(P) || isempty(fieldnames(P))
    C = {T.export_wb_none_here};
    return
end
src = struct();
if isfield(res, 'sources') && isstruct(res.sources)
    src = res.sources;
end
defs = gbd.params.definitions();
rows = {};
for k = 1:3
    D = defs([defs.step] == k & isfield(P, {defs.id}));
    if isempty(D)
        continue
    end
    if ~isempty(rows)
        rows{end + 1} = {}; %#ok<AGROW>
    end
    rows = [rows, {{T.(sprintf('ui_step%d', k))}, {T.html_parameter, T.html_value, T.html_unit, ...
        T.html_source}}]; %#ok<AGROW>
    for d = reshape(D, 1, [])
        v = P.(d.id);
        if ischar(v) || isstring(v)
            value = gbd.ui.choiceName(d.id, char(v), lang);   % as the drop-down names it
        elseif isempty(v)
            value = '—';                                % an input not filled
        else
            value = cellValue(v, lang);
        end
        if strcmp(d.kind, 'derived')
            from = [T.src_computed ': ' gbd.ui.texText(d.formula_tex, lang)];
        elseif isfield(src, d.id) && ~isempty(src.(d.id))
            from = gbd.report.sourceText(src.(d.id), lang);
        else
            from = T.src_none;
        end
        rows{end + 1} = {d.(['label_' lang]), value, d.unit, from}; %#ok<AGROW>
    end
end
C = rowsToCells(rows);
end

function C = archCells(res, lang, T)
% The comparison of the architectures: the column headings of the app's table, one row
% per candidate, rank, masses and efficiency as numbers (a dash without one).
t = gbd.ui.architectureRows(res, lang);
if height(t) == 0
    C = {T.export_wb_none_here};
    return
end
keys = {'code', 'name', 'axis', 'rotation', 'status', 'rank', 'mass', 'dm', 'eta', 'label', 'reason'};
C = cell(height(t) + 1, numel(keys));
C(1, :) = cellfun(@(k) T.(['ui_arch_col_' k]), keys, 'UniformOutput', false);
for i = 1:height(t)
    for j = 1:numel(keys)
        s = char(t.(keys{j})(i));
        if any(strcmp(keys{j}, {'rank', 'mass', 'dm'})) || (strcmp(keys{j}, 'eta') && ~strcmp(s, '–'))
            C{i + 1, j} = gbd.ui.parseNum(s, lang);         % [] when it has none
        else
            C{i + 1, j} = s;
        end
    end
end
end

function C = massCells(res, lang, T)
% The calculation step of the mass, below its title the mass every page shows (that of the drawn
% parts, gbd.arch.massOf) and the estimate of the search, whose shares the step lists.
C = entryCells(res, {'mass'}, lang, T);
if size(C, 2) < 3 || ~isstruct(res.R) || isempty(res.R.best)   % a run without this step or without a design
    return
end
[shown, weighed] = gbd.arch.massOf(res.R.best);
if weighed
    top = cell(2, size(C, 2));
    top(1, 1:3) = {gbd.ui.str('sum_mass', lang), shown, 'kg'};
    top(2, 1:3) = {gbd.ui.str('mass_search', lang), res.R.best.mass.total, 'kg'};
    C = [C(1, :); top; C(2:end, :)];
end
end

function C = entryCells(res, ids, lang, T)
% The trace entries ids, one block each, in trace order. An infinite value reads as ∞
% with its reason, read with the cause of the run (gbd.ui.resultCause); a check of one
% is not evaluated (gbd.trace.checkStates).
cause = gbd.ui.resultCause(res);
rows = {};
E = [];
if ~isempty(res.trace)
    E = res.trace(ismember({res.trace.id}, ids));
end
for e = reshape(E, 1, [])
    if ~isempty(rows)
        rows{end + 1} = {}; %#ok<AGROW>
    end
    rows{end + 1} = {e.(['title_' lang])}; %#ok<AGROW>
    rows = [rows, {{T.html_inputs}, {T.html_quantity, T.html_value, T.html_unit, T.html_source}}]; %#ok<AGROW>
    for k = 1:height(e.inputs)
        rows{end + 1} = {e.inputs.name{k}, cellValue(e.inputs.value{k}, lang, cause), e.inputs.unit{k}, ...
            gbd.report.sourceText(e.inputs.source{k}, lang, {res.trace.id})}; %#ok<AGROW>
    end
    rows = [rows, {{T.html_outputs}, {T.html_quantity, T.html_value, T.html_unit}}]; %#ok<AGROW>
    for k = 1:height(e.outputs)
        rows{end + 1} = {e.outputs.name{k}, cellValue(e.outputs.value{k}, lang, cause), e.outputs.unit{k}}; %#ok<AGROW>
    end
    rows = [rows, {{T.html_checks}, {T.html_check, T.html_value, T.html_condition, T.html_limit, ...
        T.html_unit, T.html_result}}]; %#ok<AGROW>
    [states, why] = gbd.trace.checkStates(e.checks, cause);
    for j = 1:numel(e.checks)
        c = e.checks(j);
        verdict = {opSign(c.op), cellValue(c.limit, lang), gbd.ui.stateWord(states{j}, lang)};
        if isinf(c.limit) && isfinite(c.value)      % the data of the check is missing: why, in words
            verdict = {'', '–', [verdict{3} '. ' why{j}{1 + strcmp(lang, 'en')}]};
        end
        rows{end + 1} = {gbd.report.quantityText(c.quantity, lang), cellValue(c.value, lang, cause), verdict{1}, ...
            verdict{2}, unitOf(e, c.quantity), verdict{3}}; %#ok<AGROW>
    end
end
if isempty(rows)
    C = {T.export_wb_none_here};
else
    C = rowsToCells(rows);
end
end

function C = traceCells(res, lang, T)
% One row per trace entry: its place, title, formula as text, outputs, reference.
if isempty(res.trace)
    C = {T.export_wb_none_here};
    return
end
E = reshape(res.trace, 1, []);
cause = gbd.ui.resultCause(res);
C = cell(numel(E) + 1, 5);
C(1, :) = {T.export_col_order, T.export_col_title, T.html_formula, T.html_outputs, T.html_source};
for k = 1:numel(E)
    e = E(k);
    outputs = cell(1, height(e.outputs));
    for j = 1:height(e.outputs)
        outputs{j} = strtrim(sprintf('%s = %s %s', e.outputs.name{j}, ...
            valueText(e.outputs.value{j}, lang, cause), e.outputs.unit{j}));
    end
    formula = gbd.ui.texText(e.formula_tex, lang);       % plain (plainCells)
    C(k + 1, :) = {k, e.(['title_' lang]), formula, strjoin(outputs, '; '), ...
        gbd.report.sourceText(e.(['reference_' lang]), lang, {E.id})};
end
end

function C = sensitivityCells(R, lang)
% The table of a sensitivity result, its numbers as numbers, and its notes.
S = gbd.sens.table(R, lang, 'cell');
C = rowsToCells([{{S.heading}, S.heads}, num2cell(S.cells, 2)', {{}}, num2cell(S.notes)]);
end

function [names, cells] = productionSheets(Q, lang, T, names, cells)
% The routes, the inspections and the cost of the production plan Q, a sheet each.
X = gbd.report.prodSheets(Q, lang);
W = gbd.prod.columns();
for id = {'route', 'inspection', 'cost'}
    x = X(strcmp({W.id}, id{1}));
    note = cell(2, size(x.cells, 2));
    note{2, 1} = T.export_wb_production_note;
    cells{end + 1} = [x.cells; note]; %#ok<AGROW>
    names{end + 1} = numbered(x.name, names); %#ok<AGROW>
end
end

function C = plainCells(C)
% The texts of the cells of a design sheet in plain form: every symbol as gbd.ui.prose
% writes it (zs, SH,min), the file citations as written.
for k = 1:numel(C)
    if ischar(C{k}) || isstring(C{k})
        C{k} = gbd.ui.prose(C{k}, 'plain');
    end
end
end

% ---------------------------------------------------------------- helpers

function writeSheets(file, names, cells)
% Each sheet into the workbook file, in order.
for k = 1:numel(names)
    writecell(cells{k}, file, 'Sheet', names{k}, 'UseExcel', false);
end
end

function name = numbered(base, taken)
% The sheet name base, numbered when taken (Excel compares sheet names without case),
% within 31 characters.
name = base;
n = 1;
while any(strcmpi(name, taken))
    n = n + 1;
    tag = sprintf(' (%d)', n);
    name = [strtrim(base(1:min(end, 31 - numel(tag)))) tag];
end
end

function C = rowsToCells(rows)
% Rows of differing length as one cell array, the short rows ending in empty cells.
C = cell(numel(rows), max(cellfun(@numel, rows)));
for r = 1:numel(rows)
    C(r, 1:numel(rows{r})) = rows{r};
end
end

function c = cellValue(v, lang, cause)
% A value of the trace or of the run as a cell: a number as a number ([] when it is not
% known), a vector as text in the number format of lang (as gbd.report.calcSheet
% writes it), a text as it is. An infinite value is text: ∞ with its reason
% (gbd.ui.valueText, read with cause, default 'unbounded'), never Inf.
if nargin < 3
    cause = 'unbounded';
end
if ischar(v) || isstring(v)
    c = char(v);
elseif (isnumeric(v) || islogical(v)) && ~isempty(v) && any(isinf(double(v(:))))
    c = gbd.ui.valueText(double(v(:).'), lang, 'Cause', cause);
elseif (isnumeric(v) || islogical(v)) && isscalar(v)
    if isnan(v)
        c = [];
    else
        c = double(v);
    end
elseif (isnumeric(v) || islogical(v)) && ~isempty(v)
    c = gbd.ui.fmt(double(v(:).'), lang, 'Significant', 10);
else
    c = [];
end
end

function s = valueText(v, lang, cause)
% A value of the trace as text in the number format of lang; a dash when not known; an
% infinite one as ∞ with its reason (gbd.ui.valueText, read with cause, default
% 'unbounded').
if nargin < 3
    cause = 'unbounded';
end
if ischar(v) || isstring(v)
    s = char(v);
elseif (isnumeric(v) || islogical(v)) && ~isempty(v) && any(isinf(double(v(:))))
    s = gbd.ui.valueText(double(v), lang, 'Cause', cause);
elseif (isnumeric(v) || islogical(v)) && ~isempty(v) && ~all(isnan(v))
    s = gbd.ui.fmt(double(v), lang);
else
    s = '—';
end
end

function s = opSign(op)
% The operator of a check as a sign.
signs = {'>=', '≥'; '<=', '≤'; '==', '='; '<', '<'; '>', '>'};
s = signs{strcmp(signs(:, 1), op), 2};
end
