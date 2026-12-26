function [B, D] = goals(res, F, checkOf)
%GOALS The report and the data of the goals.
%   [B, D] = gbd.report.pages.goals(res, F, checkOf) for the design shown (gbd.run), the designs
%   found F (gbd.goal.search, gbd.goal.others) and checkOf(d), the full check of a design of F
%   ([] for none): the goal and the conditions asked for, the designs with why each is on the
%   list, their value for every measure, what more mass buys, why no better one was chosen and
%   where the app did not search, as a document and as data sets.

T = @(key, varargin) gbd.calc.shared.say(['goalpage_' key], varargin{:});
C = gbd.arch.catalog();
best = F.designs(1);
goal = {F.goal.name_tr, F.goal.name_en};
names = @(d) both(@(lang) gbd.arch.byCode(C, d.arch).describe(d.L, lang).name);
kg = @(m) both(@(lang) gbd.ui.fmt(m, lang, 'Decimals', 1));
B = start('design.goals', T('doc_lead', goal, names(best), kg(best.mass)), '', {T('doc_purpose')});
q = both(@(lang) [gbd.tools.design.conditionText(F.q, lang) '.']);
t = T('shown', goal);
B = gbd.report.doc.add(B, 'inputs', {gbd.report.doc.text(t{:}), gbd.report.doc.text(q{:})});
D = struct([]);
[b, d, rest] = inputRows(res.params, res.sources, 'design_inputs', true);
B = gbd.report.doc.add(B, 'inputs', b);
B = gbd.report.doc.add(B, 'appendix', rest);
D = [D, d];
if ~isempty(F.counts)
    t = T('space_text', F.counts.variants, F.counts.measured);
    B = gbd.report.doc.add(B, 'method', gbd.report.doc.text(t{:}));
    key = 'not_proven_short';
    if F.proven
        key = 'proven';
    end
    t = T(key);
    B = gbd.report.doc.add(B, 'method', gbd.report.doc.text(t{:}));
    [B, D] = figureOf(B, D, F);
else
    t = T('space_mass');
    B = gbd.report.doc.add(B, 'method', gbd.report.doc.text(t{:}));
end

% ---- the designs, and their value for every measure
n = numel(F.designs);
R = cell(n, 7);
ids = {'mass', 'efficiency', 'overhaul', 'size', 'margin', 'cost', 'quiet'};
G = gbd.goal.catalog();
M = cell(numel(ids), n + 1);
for k = 1:n
    d = F.designs(k);
    w = both(@(lang) gbd.arch.byCode(C, d.arch).describe(d.L, lang).teeth);
    m = both(@(lang) gbd.arch.byCode(C, d.arch).describe(d.L, lang).modules);
    v = gbd.audit.verdict(checkOf(d));
    R(k, :) = {k, both(@(lang) strjoin(cellfun(@(r) roleText(r, lang), d.roles, 'UniformOutput', false), '. ')), names(d), w, m, d.mass, ...
        {v.name_tr, v.name_en}};
    for j = 1:numel(ids)
        x = NaN;
        if isfield(d.M, ids{j})
            x = d.M.(ids{j}).value;
        end
        M{j, k + 1} = both(@(lang) gbd.ui.amountText(x, G(strcmp({G.id}, ids{j})).unit, lang));
    end
end
M(:, 1) = cellfun(@(id) both(['goal_measure_' id]), ids(:), 'UniformOutput', false);
noteOf = cellfun(@(a, b) [a ' ' b], T('doc_designs_note'), both('mass_list_estimate'), 'UniformOutput', false);
[b, d] = listed('goal_designs', T('doc_designs'), noteOf, {say('col_no'), T('doc_col_role'), T('col_design'), T('col_teeth'), ...
    T('doc_col_modules'), both('goal_measure_mass'), T('doc_col_state')}, R, 'Units', {'', '', '', '', '', 'kg', ''}, 'Widths', [5 20 20 20 13 8 14]);
D = [D, d];
B = gbd.report.doc.add(B, 'results', b);
heads = [{T('doc_col_measure')}, arrayfun(@(k) {sprintf('%d', k), sprintf('%d', k)}, 1:n, 'UniformOutput', false)];
[b, d] = listed('goal_measures', T('doc_measures'), T('doc_measures_note'), heads, M);
D = [D, d];
B = gbd.report.doc.add(B, 'results', b);
for k = 1:n
    X = F.designs(k).X;
    B = gbd.report.doc.add(B, 'results', gbd.report.doc.text([sprintf('%d. ', k) X.why_tr], [sprintf('%d. ', k) X.why_en]));
end
if ~isempty(F.steps)
    [~, tr] = gbd.tools.design.stepRows(F, 'tr');
    [heads, en] = gbd.tools.design.stepRows(F, 'en');
    first = gbd.tools.design.stepRows(F, 'tr');
    cells = cellfun(@(a, b) {a, b}, tr, en, 'UniformOutput', false);
    [b, d] = listed('goal_steps', T('head_steps'), T('doc_steps_note'), cellfun(@(a, b) {a, b}, first, heads, 'UniformOutput', false), cells);
    D = [D, d];
    B = gbd.report.doc.add(B, 'results', b);
end

% ---- what was left behind, and what was not searched
if ~isempty(F.log)
    [first, tr] = gbd.tools.design.droppedRows(F, 'tr', Inf);
    [heads, en] = gbd.tools.design.droppedRows(F, 'en', Inf);
    cells = cellfun(@(a, b) {a, b}, tr, en, 'UniformOutput', false);
    pairs = cellfun(@(a, b) {a, b}, first, heads, 'UniformOutput', false);
    [~, d] = listed('goal_dropped', T('head_dropped'), T('dropped_text', numel(F.log)), pairs, cells);
    D = [D, d];
    b = listed('x', T('head_dropped'), {'', ''}, pairs, cells(1:min(end, 20), :));
    t = T('dropped_text', numel(F.log));
    B = gbd.report.doc.add(B, 'checks', {gbd.report.doc.text(t{:}), b});
end
for key = [{'space_not', 'doc_limits'}, repmat({'unchecked'}, 1, ~isempty(F.unchecked))]
    t = T(key{1});
    B = gbd.report.doc.add(B, 'limits', gbd.report.doc.text(t{:}));
end
end

function [B, D] = figureOf(B, D, F)
note = gbd.calc.shared.say('goalpage_chart_text');
if ~isempty(F.steps)
    B = gbd.report.doc.add(B, 'figures', gbd.report.doc.figure(@(ax, lang) gbd.goal.drawSteps(ax, F, lang), {'', ''}, note));
end
end

function s = roleText(role, lang)
if startsWith(role, 'step_') && ~strcmp(role, 'step_free')
    s = sprintf(gbd.ui.str('goalpage_role_step', lang), gbd.ui.amountText(str2double(role(6:end)), '%', lang));
else
    s = gbd.ui.str(['goalpage_role_' strrep(role, 'step_free', 'free')], lang);
end
end
