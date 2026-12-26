function [B, D] = audit(res, A, own)
%AUDIT The report and the data of the full check.
%   [B, D] = gbd.report.pages.audit(res, A, own) for a design (gbd.run), its full check A
%   (gbd.audit.run) and the user's own limits (gbd.audit.limits): whether it meets every
%   condition, the conditions not met with their remedies, every condition with its load case,
%   value, limit, margin, state and source, those that could not be evaluated with the reason,
%   and the calculations done, as a document and as data sets.

T = @(key, varargin) gbd.calc.shared.say(['auditpage_' key], varargin{:});
k = gbd.audit.criteria(own);
v = gbd.audit.verdict(A);
state = {'ok', 'pass'; 'fail', 'finding'; 'warn', 'not_evaluated'; 'na', ''};
B = start('design.audit', {v.answer_tr, v.answer_en}, state{strcmp(state(:, 1), v.tone), 2}, {T('doc_purpose')});
B = gbd.report.doc.add(B, 'lead', gbd.report.doc.text(v.name_tr, v.name_en));
if ~isempty(v.open_tr)
    B = gbd.report.doc.add(B, 'lead', gbd.report.doc.text(v.open_tr, v.open_en));
end
name = both(@(lang) gbd.arch.byCode(res.catalog, res.arch).describe(res.R.best, lang).name);
t = T('design', name, gbd.arch.massOf(res.R.best));
B = gbd.report.doc.add(B, 'inputs', gbd.report.doc.text(t{:}));
D = struct([]);
[b, d, rest] = inputRows(res.params, res.sources, 'design_inputs', true);
B = gbd.report.doc.add(B, 'inputs', b);
B = gbd.report.doc.add(B, 'appendix', rest);
D = [D, d];
t = T('doc_method');
B = gbd.report.doc.add(B, 'method', gbd.report.doc.text(t{:}));
t = T(['doc_method_' A.tier]);
B = gbd.report.doc.add(B, 'method', gbd.report.doc.text(t{:}));

% ---- every condition
rows = A.rows;
[~, at] = ismember({rows.id}, {k.id});
k = k(at);
n = numel(rows);
word = @(r) T(['word_' r.state]);
C = cell(n, 11);
for j = 1:n
    r = rows(j);
    limit = r.limit;
    if isnan(limit)
        limit = [];
    end
    C(j, :) = {both(['audit_group_' r.group]), {r.name_tr, r.name_en}, {k(j).case_tr, k(j).case_en}, number(r.value), limit, ...
        {unitOf(r.unit), unitOf(r.unit)}, number(100 * r.margin), word(r), {r.part_tr, r.part_en}, {r.reason_tr, r.reason_en}, ...
        sourceOf(k(j))};
end
heads = {T('col_group'), T('col_condition'), T('col_case'), T('col_value'), T('col_limit'), say('col_unit'), T('doc_margin'), ...
    T('col_state'), T('col_part'), T('col_reason'), T('col_source')};
[~, d] = listed('audit_rows', T('doc_rows'), T('doc_rows_note'), heads, C);
D = [D, d];
short = cell(n, 6);
for j = 1:n
    r = rows(j);
    key = 'least';
    if strcmp(r.sense, 'max')
        key = 'most';
    end
    limit = {k(j).limit_tr, k(j).limit_en};
    if ~isnan(r.limit)
        limit = T(key, both(@(lang) gbd.ui.amountText(r.limit, r.unit, lang)));
    end
    short(j, :) = {{r.name_tr, r.name_en}, {k(j).case_tr, k(j).case_en}, both(@(lang) gbd.ui.amountText(r.value, r.unit, lang)), ...
        limit, word(r), sourceOf(k(j))};
end
for g = unique({rows.group}, 'stable')
    mine = strcmp({rows.group}, g{1});
    b = listed('x', both(['audit_group_' g{1}]), {'', ''}, heads([2 3 4 5 8 11]), short(mine, :), 'Widths', [21 19 9 12 15 24]);
    B = gbd.report.doc.add(B, 'results', b);
end
judged = rows(ismember({rows.state}, {'pass', 'cured', 'fail'}) & isfinite([rows.margin]));
if ~isempty(judged)
    B = gbd.report.doc.add(B, 'figures', gbd.report.doc.figure(@(ax, lang) gbd.audit.drawMargins(ax, rows, lang), T('doc_chart'), T('doc_chart_note')));
end

% ---- what is not met, and what can solve it
if isempty(v.failed)
    t = T('fail_none');
    B = gbd.report.doc.add(B, 'checks', gbd.report.doc.text(t{:}));
    B = gbd.report.doc.add(B, 'actions', gbd.report.doc.text(t{:}));
else
    X = gbd.audit.cures();
    C = cell(0, 4);
    for r = v.failed
        mine = X(cellfun(@(x) any(strcmp(x, r.id)), {X.criteria}));
        [~, order] = sort([mine.order]);
        mine = mine(order);
        cure = T('fail_cure_none');
        if ~isempty(mine)
            cure = {strjoin({mine.what_tr}, ', '), strjoin({mine.what_en}, ', ')};
        end
        C(end + 1, :) = {{r.name_tr, r.name_en}, {r.much_tr, r.much_en}, {r.reason_tr, r.reason_en}, cure}; %#ok<AGROW>
    end
    [b, d] = listed('audit_failed', T('doc_fail'), T('doc_fail_note'), {T('col_condition'), T('col_margin'), T('col_reason'), T('fail_cure')}, ...
        C, 'Widths', [26 16 30 28]);
    D = [D, d];
    B = gbd.report.doc.add(B, 'checks', b);
    t = T('doc_fail_note');
    B = gbd.report.doc.add(B, 'actions', gbd.report.doc.text(t{:}));
end

% ---- what the app sized itself so that a condition holds
S = gbd.size.list(res);
if isempty(S)
    t = gbd.calc.shared.say('size_list_none');
    B = gbd.report.doc.add(B, 'results', gbd.report.doc.text(t{:}));
else
    C = [{S.what_tr; S.what_en}; {S.change_tr; S.change_en}; {S.why_tr; S.why_en}];
    C = arrayfun(@(j) {{C{1, j}, C{2, j}}, {C{3, j}, C{4, j}}, {C{5, j}, C{6, j}}}, 1:numel(S), 'UniformOutput', false);
    [b, d] = listed('audit_sizes', gbd.calc.shared.say('size_list_title'), gbd.calc.shared.say('size_list_text'), ...
        {gbd.calc.shared.say('size_col_what'), gbd.calc.shared.say('size_col_change'), ...
        gbd.calc.shared.say('size_col_why')}, vertcat(C{:}), 'Widths', [30 26 44]);
    D = [D, d];
    B = gbd.report.doc.add(B, 'results', b);
end
open = rows(strcmp({rows.state}, 'not_evaluated'));
if ~isempty(open)
    C = [arrayfun(@(r) {r.name_tr, r.name_en}, open(:), 'UniformOutput', false), ...
        arrayfun(@(r) {r.reason_tr, r.reason_en}, open(:), 'UniformOutput', false)];
    b = listed('x', T('doc_open'), {'', ''}, {T('col_condition'), T('col_reason')}, C, 'Widths', [36 64]);
    t = T('doc_open_note');
    B = gbd.report.doc.add(B, 'limits', {gbd.report.doc.text(t{:}), b});
end
t = T('doc_limits');
B = gbd.report.doc.add(B, 'limits', gbd.report.doc.text(t{:}));

% ---- the calculations behind it
C = arrayfun(@(u) {{u.title_tr, u.title_en}, T(['used_' u.state]), u.seconds}, A.used(:), 'UniformOutput', false);
if ~isempty(C)
    [b, d] = listed('audit_used', T('doc_used'), T('doc_used_note'), {say('col_calc'), T('col_state'), T('doc_seconds')}, ...
        vertcat(C{:}), 'Units', {'', '', 's'}, 'Widths', [50 30 20]);
    D = [D, d];
    B = gbd.report.doc.add(B, 'appendix', b);
end
S = unique(arrayfun(@(x) [x.source_tr '|' x.source_en], k, 'UniformOutput', false), 'stable');
S = S(~strcmp(S, '|'));
C = cellfun(@(s) {strsplit(s, '|')}, S(:), 'UniformOutput', false);
B = gbd.report.doc.add(B, 'sources', listed('x', {'', ''}, {'', ''}, {T('col_source')}, vertcat(C{:}), 'Widths', 100));
end

function x = number(x)
if isnan(x)
    x = [];
end
end

function u = unitOf(u)
if strcmp(u, '–')
    u = '';
end
end

function s = sourceOf(k)
o = both(['audit_origin_' k.origin]);
s = {[o{1} '. ' k.source_tr], [o{2} '. ' k.source_en]};
end
