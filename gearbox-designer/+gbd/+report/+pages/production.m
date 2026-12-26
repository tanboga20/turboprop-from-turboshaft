function [B, D] = production(tool, Q, part, answer, covered)
%PRODUCTION The report and the data of a page of the production.
%   [B, D] = gbd.report.pages.production(tool, Q, part, answer, covered)
%     tool      production.route, .dfm, .inspection, .materials, .cost or .sheet
%     Q         the production plan (gbd.prod.plan)
%     part      the id of the part shown, '' for all of them
%     answer    what the page says at the top: a struct with state (pass, finding or
%               not_evaluated) and head and text, each {tr, en}
%     covered   what the page covers (gbd.tools.CoverageTable): item, state and reason
%   The report B is about the part shown; the production sheet's page has a line per part.
%   The data sets D hold the tables of the page for every part of the plan, with the source
%   of each row (gbd.prod.rows).

name = extractAfter(tool, '.');
tables = {name};
switch name
    case 'materials'
        tables = {'materials', 'heat'};
    case 'cost'
        tables = {'cost', 'missing', 'summary'};
    case 'sheet'
        tables = {'summary'};
end
S = Q;                                              % the plan of what the page shows
every = isempty(part) || strcmp(name, 'sheet');
if ~every
    S.items = Q.items(arrayfun(@(i) strcmp(i.part.id, part), Q.items));
    S.total.missing = Q.total.missing(strcmp({Q.total.missing.part}, part));
end

lead = cellfun(@(h, t) strtrim([regexprep(h, '\.$', '') '. ' t]), answer.head, answer.text, 'UniformOutput', false);
B = start(tool, lead, answer.state, {word([name '_purpose'])});
B = gbd.report.doc.add(B, 'method', said([name '_method']));
if every
    B = gbd.report.doc.add(B, 'inputs', said('input_all', numel(S.items)));
else
    it = S.items(1);
    grade = {'–', '–'};
    if ~isempty(it.grade)
        grade = {it.grade.name, it.grade.name};
    end
    B = gbd.report.doc.add(B, 'inputs', said('input_part', {it.part.name_tr, it.part.name_en}, it.part.partNo, ...
        it.part.qty, grade, both(gbd.prod.blankKey(it))));
end
if any(strcmp(name, {'cost', 'sheet'}))
    B = gbd.report.doc.add(B, 'inputs', said('input_batch', Q.settings.batch));
end
B = gbd.report.doc.add(B, 'results', results(name, S, every));

checks = {};
if ~every && any(strcmp(name, {'route', 'dfm'}))
    checks = num2cell(reshape(it.route.checks, 1, []));
end
if ~every && any(strcmp(name, {'materials', 'dfm'})) && ~isempty(it.heat)
    checks = [checks, num2cell(reshape(it.heat.checks, 1, []))];
end
if isempty(checks)
    B = gbd.report.doc.add(B, 'checks', {}, word('no_checks'));
else
    B = gbd.report.doc.add(B, 'checks', cellfun(@(c) gbd.report.doc.check(c), checks, 'UniformOutput', false));
end
B = gbd.report.doc.add(B, 'figures', {}, word('no_figures'));
advice = pairs(S, 'dfm', {'state', 'action'});
advice = advice(strcmp(advice(:, 1), 'finding') & ~cellfun(@(t) isempty(t{1}), advice(:, 2)), 2);
if any(strcmp(name, {'dfm', 'sheet'})) && ~isempty(advice)
    B = gbd.report.doc.add(B, 'actions', listOf(advice));
else
    B = gbd.report.doc.add(B, 'actions', {}, word('no_actions'));
end
open = covered(~strcmp({covered.state}, 'supported'));
B = gbd.report.doc.add(B, 'limits', listOf(arrayfun(@(c) {[c.item_tr ': ' c.reason_tr], ...
    [c.item_en ': ' c.reason_en]}, open, 'UniformOutput', false)));
B = gbd.report.doc.add(B, 'limits', gbd.report.doc.text(gbd.ui.str('production_disclaimer', 'tr'), ...
    gbd.ui.str('production_disclaimer', 'en')));
from = pairs(S, 'sources', {'source', 'basis', 'group'});    % those of this page
GROUPS = struct('route', {{'blank', 'route'}}, 'dfm', {{'heat', 'route', 'dfm'}}, 'inspection', {{'inspection'}}, ...
    'materials', {{'material', 'heat'}}, 'cost', {{'cost'}}, ...
    'sheet', {{'material', 'blank', 'heat', 'route', 'dfm', 'inspection', 'cost'}});
own = cellfun(@(g) gbd.ui.str(['production_group_' g], 'tr'), GROUPS.(name), 'UniformOutput', false);
from = from(cellfun(@(s, g) ~isempty(s{1}) && any(strcmp(g{1}, own)), from(:, 1), from(:, 3)), :);
[~, k] = unique(cellfun(@(t) t{1}, from(:, 1), 'UniformOutput', false), 'stable');
if isempty(k)
    B = gbd.report.doc.add(B, 'sources', {}, word('no_sources'));       % a bought part takes nothing from them
else
    B = gbd.report.doc.add(B, 'sources', listOf(cellfun(@(s, b) {tagged(s{1}, b{1}), tagged(s{2}, b{2})}, ...
        from(k, 1), from(k, 2), 'UniformOutput', false)));
end

D = cell(1, numel(tables));
W = gbd.prod.columns();
for k = 1:numel(tables)
    w = W(strcmp({W.id}, tables{k}));
    note = word('note');
    if any(strcmp(tables{k}, {'summary', 'missing'}))
        note = word('note_plain');
    end
    [heads, C] = cells(Q, tables{k});
    [~, D{k}] = listed(['production_' tables{k}], {w.label_tr, w.label_en}, note, heads, C);
end
D = [D{:}];
end

% ---------------------------------------------------------------- the tables of the report

function b = results(name, S, every)
% The tables of the part, in the columns a page of paper has room for.
switch name
    case 'route'
        [C, W] = cut(S, 'route', {'no', 'op', 'machine', 'why', 'gate'}, [6 20 17 32 25]);
        out = cellfun(@isnan, C(:, 1));
        b = {gbd.report.doc.table(C(~out, :), W)};
        if any(out)
            W = W([2 4]);
            [W.width] = deal(30, 70);
            b{2} = gbd.report.doc.table(C(out, [2 4]), W, 'Title', word('left_out'));
        end
    case 'dfm'
        if every
            [C, W] = cut(S, 'dfm', {'name', 'check', 'state', 'evidence'}, [24 24 16 36]);
            W(1).type = 'group';
            C = C(ismember(C(:, 3), {'finding', 'not_evaluated'}), :);
        else
            [C, W] = cut(S, 'dfm', {'check', 'state', 'evidence'}, [30 16 54]);
        end
        b = {gbd.report.doc.table(C, W)};
        if isempty(C)
            b = {said('dfm_nothing')};
        end
    case 'inspection'
        [C, W] = cut(S, 'inspection', {'no', 'check', 'lo', 'hi', 'unit', 'method', 'after_op', 'state'}, ...
            [6 18 8 8 7 28 12 13]);
        b = {gbd.report.doc.table(C, W)};
    case 'materials'
        b = {values(S, 'materials'), values(S, 'heat')};
        b = b(~cellfun(@isempty, b));
        if isempty(b)
            b = {said('no_material')};
        end
    case 'cost'
        if every
            [C, W] = cut(S, 'summary', {'name', 'qty', 'time_min', 'time_lo', 'time_hi', 'cost', 'state'}, ...
                [30 8 12 12 12 12 14]);
            C(:, 3:5) = cellfun(@(x) round(x), C(:, 3:5), 'UniformOutput', false);
        else
            [C, W] = cut(S, 'cost', {'op', 'item', 'amount', 'unit', 'price', 'cost', 'main_min', 'aux_min', ...
                'setup_min', 'lo_min', 'hi_min'}, [14 16 7 7 8 8 8 9 8 7.5 7.5]);
            C(:, [3 7 10 11]) = cellfun(@(x) round(x, 3, 'significant'), C(:, [3 7 10 11]), 'UniformOutput', false);
        end
        b = {gbd.report.doc.table(C, W)};
        M = pairs(S, 'missing', {'item'});
        if ~isempty(M)
            [~, k] = unique(cellfun(@(t) t{1}, M, 'UniformOutput', false), 'stable');
            b = [b, {said('missing', numel(k)), listOf(M(k))}];
        end
    otherwise
        [C, W] = cut(S, 'summary', {'part_no', 'name', 'qty', 'grade', 'heat', 'n_ops', 'time_min', 'state'}, ...
            [13 23 7 14 13 8 9 13]);
        C(:, 7) = cellfun(@(x) round(x), C(:, 7), 'UniformOutput', false);
        b = {gbd.report.doc.table(C, W)};
end
end

function b = values(S, table)
% One part's row as a list of properties and values: more columns than a page is wide.
[heads, C] = cells(S, table);
W = gbd.prod.columns(table);
b = [];
if isempty(C)
    return
end
R = cell(0, 2);
for j = find(~ismember({W.id}, {'part_no', 'name', 'source', 'basis', 'note', 'state'}))
    v = C{1, j};
    if iscell(v) && ~isempty(v{1})
        R(end + 1, :) = {heads{j}, v}; %#ok<AGROW>
    elseif ~iscell(v) && ~isnan(v)
        R(end + 1, :) = {heads{j}, {gbd.ui.fmt(v, 'tr'), gbd.ui.fmt(v, 'en')}}; %#ok<AGROW>
    end
end
T = gbd.prod.columns();
T = T(strcmp({T.id}, table));
b = listed('x', {T.label_tr, T.label_en}, {'', ''}, {word('col_property'), word('col_value')}, R, 'Widths', [45 55]);
end

function [C, W] = cut(S, table, ids, widths)
% Some columns of a table of the plan with their widths [%].
C = pairs(S, table, ids);
W = gbd.prod.columns(table);
[~, k] = ismember(ids, {W.id});
W = W(k);
w = num2cell(widths);
[W.width] = w{:};
end

function C = pairs(S, table, ids)
% Some columns of a table: a text as {tr, en}, a number as it is, a state as its id.
A = gbd.prod.rows(S, table, 'tr');
E = gbd.prod.rows(S, table, 'en');
W = gbd.prod.columns(table);
C = cell(size(A, 1), numel(ids));
for j = 1:numel(ids)
    k = find(strcmp({W.id}, ids{j}));
    C(:, j) = A(:, k);
    if strcmp(W(k).type, 'text')
        C(:, j) = cellfun(@(a, e) {a, e}, A(:, k), E(:, k), 'UniformOutput', false);
    end
end
end

function [heads, C] = cells(S, table)
% The whole table with its headings, a state as its word.
W = gbd.prod.columns(table);
C = pairs(S, table, {W.id});
heads = arrayfun(@(w) {w.label_tr, w.label_en}, W, 'UniformOutput', false);
for j = find(strcmp({W.type}, 'state'))
    C(:, j) = cellfun(@(s) both(['production_state_' s]), C(:, j), 'UniformOutput', false);
end
end

function b = listOf(T)
% Texts {tr, en} as a list.
b = gbd.report.doc.text(cellfun(@(t) t{1}, reshape(T, 1, []), 'UniformOutput', false), ...
    cellfun(@(t) t{2}, reshape(T, 1, []), 'UniformOutput', false));
end

function s = tagged(s, basis)
if ~isempty(basis)
    s = [s ' (' basis ')'];
end
end

function t = word(key, varargin)
t = gbd.calc.shared.say(['prodreport_' key], varargin{:});
end

function b = said(key, varargin)
t = word(key, varargin{:});
b = gbd.report.doc.text(t{:});
end
