function [B, D] = architectures(res)
%ARCHITECTURES The report and the data of the comparison of the arrangements.
%   [B, D] = gbd.report.pages.architectures(res) for a gbd.run result res whose screening
%   ran: a row per arrangement (gbd.ui.architectureRows) with its mass, its efficiency or
%   why it is out, as a document and as data sets.

T = {gbd.ui.architectureRows(res, 'tr'), gbd.ui.architectureRows(res, 'en')};
n = height(T{1});
good = nnz(~isnan([res.candidates.mass]));
if good == 0
    B = start('design.arch', say('arch_lead_none'), 'finding', {say('arch_purpose_1'), say('arch_purpose_2')});
elseif isfield(res.R, 'sized') && isfield(res.R.sized, 'teeth') && ~isempty(res.R.sized.teeth)
    id = 'goal_arch_lead_teeth';
    switch res.R.sized.teeth.cause
        case {'hot_mass', 'hot_own'}
            id = 'goal_arch_lead_hot';
        case 'planet_life'
            id = 'goal_arch_lead_planet';
    end
    B = start('design.arch', both(id), 'pass', {say('arch_purpose_1'), say('arch_purpose_2')});
elseif strcmp(res.mode, 'chosen')
    B = start('design.arch', both('goal_arch_lead'), 'pass', {say('arch_purpose_1'), say('arch_purpose_2')});
elseif strcmp(res.mode, 'forced')
    B = start('design.arch', say('arch_lead_forced', res.arch), 'pass', {say('arch_purpose_1'), say('arch_purpose_2')});
else
    best = res.candidates(strcmp({res.candidates.code}, res.arch));
    B = start('design.arch', say('arch_lead', good, res.arch, gbd.calc.shared.short(best.mass)), 'pass', ...
        {say('arch_purpose_1'), say('arch_purpose_2')});
end
keys = {'code', 'name', 'axis', 'rotation', 'status', 'rank', 'mass', 'dm', 'eta', 'label', 'reason'};
C = cell(n, numel(keys));
for i = 1:n
    for j = 1:numel(keys)
        t = {char(T{1}.(keys{j})(i)), char(T{2}.(keys{j})(i))};
        C{i, j} = t;
        if any(strcmp(keys{j}, {'rank', 'mass', 'dm', 'eta'}))
            C{i, j} = gbd.ui.parseNum(t{2}, 'en');
        end
    end
end
heads = cellfun(@(k) regexprep(both(['ui_arch_col_' k]), '\s*[\[(][^\])]*[\])]$', ''), keys, 'UniformOutput', false);
[~, D] = listed('arch_rows', say('arch_title'), say('arch_note'), heads, C, 'Units', ...
    {'', '', '', '', '', '', 'kg', 'kg', '%', '', ''});
b = listed('x', {'', ''}, {'', ''}, heads([1 2 5 6 7 8 9]), C(:, [1 2 5 6 7 8 9]), 'Units', ...
    {'', '', '', '', 'kg', 'kg', '%'}, 'Widths', [8 30 20 8 12 12 10]);
B = gbd.report.doc.add(B, 'inputs', paragraph('arch_inputs'));
B = gbd.report.doc.add(B, 'method', {paragraph('arch_method_1'), paragraph('arch_method_2')});
B = gbd.report.doc.add(B, 'results', {paragraph('arch_results'), b});
why = find(cellfun(@(t) ~isempty(t{1}), C(:, 11)));
if ~isempty(why)
    b = listed('x', say('arch_why_title'), {'', ''}, heads([1 11]), C(why, [1 11]), 'Widths', [10 90]);
    B = gbd.report.doc.add(B, 'results', b);
end
if good > 0
    [blocks, d] = nearDesigns(res);
    B = gbd.report.doc.add(B, 'results', blocks);
    D = [D, d];
end
if any(strcmp(gbd.report.figures(res), 'architectures.png'))
    B = gbd.report.doc.add(B, 'figures', drawing(res, 'architectures.png', say('fig_arch')));
end
B = gbd.report.doc.add(B, 'limits', paragraph('arch_limits'));
E = res.trace(ismember({res.trace.id}, {'arch.screen', 'arch.select'}));
B = gbd.report.doc.add(B, 'sources', referenceList(E));
end

function [blocks, D] = nearDesigns(res)
% The designs practically as light as the lightest one, side by side (gbd.goal.nearEqual).
N = gbd.goal.nearEqual(res);
T = gbd.goal.nearText(N);
textOf = @(t) gbd.report.doc.text(t{:});
D = struct([]);
blocks = [{gbd.report.doc.text(gbd.ui.str('near_title', 'tr'), gbd.ui.str('near_title', 'en'), 'Style', 'heading'), textOf(T.lead)}, ...
    cellfun(textOf, T.notes, 'UniformOutput', false)];
if ~T.table
    return
end
C = cell(numel(N.rows), 13);
for k = 1:numel(N.rows)
    r = N.rows(k);
    state = {'', ''};
    if r.is_shown
        state = both('near_shown');
    end
    if ~isempty(T.marks{k}{1})
        state = regexprep(strcat(state, {', '}, T.marks{k}), '^, ', '');
    end
    C(k, :) = {r.name, r.teeth, r.modules, round(r.mass, 1), round(r.pct, 1), round(r.efficiency.value, 2), ...
        round(r.life.value, 3, 'significant'), r.parts.value, round(r.margin.value, 2), r.life.of, r.margin.of, state, r.arch};
end
ids = {'ui_arch_col_name', 'near_col_teeth', 'near_col_modules', 'ui_arch_col_mass', 'near_col_pct', 'ui_arch_col_eta', ...
    'near_col_life', 'near_col_parts', 'near_col_margin', 'near_col_life_of', 'near_col_margin_of', 'ui_arch_col_status', ...
    'ui_arch_col_code'};
heads = cellfun(@(id) regexprep(both(id), '\s*\[[^\]]*\]$', ''), ids, 'UniformOutput', false);
units = {'', '', '', 'kg', '%', '%', 'h', '', '×', '', '', '', ''};
[~, D] = listed('arch_near', both('near_title'), T.lead, heads, C, 'Units', units);
j = [13 2 4 5 6 7 8 9 12];
b = listed('x', {'', ''}, {'', ''}, heads(j), C(:, j), 'Units', units(j), 'Widths', [7 26 10 12 10 12 8 9 12]);
j = [13 2 3 10 11];
of = listed('x', both('near_table_of'), {'', ''}, heads(j), C(:, j), 'Widths', [7 26 17 25 25]);
blocks = [blocks(1:2), {textOf(T.asked), b, of}, blocks(3:end), cellfun(textOf, T.gaps, 'UniformOutput', false)];
end
