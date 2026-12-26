function [B, D] = result(res)
%RESULT The report and the data of the design result.
%   [B, D] = gbd.report.pages.result(res) for a gbd.run result res with a design: the
%   summary, every input with where it comes from, the steps in a sentence each, the masses
%   with that of the accessory gearbox where there is one, every check, the warnings of the design (gbd.report.designWarnings) and what the design
%   does not cover (gbd.report.designCoverage), as a document (gbd.report.doc.new) and as
%   data sets (gbd.report.dataset).

good = all(arrayfun(@(e) isempty(e.checks) || all([e.checks.pass]), res.trace));
state = {'finding', 'pass'};
mass = {gbd.ui.fmt(gbd.arch.massOf(res.R.best), 'tr', 'Decimals', 1), gbd.ui.fmt(gbd.arch.massOf(res.R.best), 'en', 'Decimals', 1)};
a = gbd.arch.byCode(res.catalog, res.arch);
name = both(@(lang) a.describe(res.R.best, lang).name);
key = {'result_lead_finding', 'result_lead_good'};
if ~startsWith(name{1}, res.arch)
    name = strcat(res.arch, {', '}, name);
end
B = start('design.result', say(key{1 + good}, name, mass), state{1 + good}, ...
    {say('result_purpose_1'), say('result_purpose_2')});
[b, D, rest] = inputRows(res.params, res.sources, 'design_inputs', true);
B = gbd.report.doc.add(B, 'inputs', b);
B = gbd.report.doc.add(B, 'appendix', rest);

% ---- the steps, a sentence each
E = reshape(res.trace, 1, []);
C = cell(0, 3);
for k = 1:numel(E)
    first = @(lang) firstSentence(E(k).(['guide_' lang]).purpose);
    C(k, :) = {k, {E(k).title_tr, E(k).title_en}, both(first)};
end
[b, d] = listed('design_steps', say('steps_title'), say('steps_note'), {say('col_no'), say('col_calc'), say('col_what')}, ...
    C, 'Widths', [6 34 60]);
D(end + 1) = d;
B = gbd.report.doc.add(B, 'method', {paragraph('result_method', toolTitle('design.trace')), b});

% ---- the summary and the masses
[~, tr] = gbd.report.summaryText(res, 'tr');
[~, en] = gbd.report.summaryText(res, 'en');
rows = arrayfun(@(k) {{strtrim(tr{k, 1}), strtrim(en{k, 1})}, {tr{k, 2}, en{k, 2}}}, (1:min(size(tr, 1), size(en, 1))).', ...
    'UniformOutput', false);
[b, d] = listed('design_summary', say('summary_title'), say('summary_note'), {say('col_quantity'), say('col_value')}, ...
    vertcat(rows{:}), 'Widths', [40 60]);
D(end + 1) = d;
B = gbd.report.doc.add(B, 'results', b);
[b, d] = massRows(res);
if ~isempty(b)
    D(end + 1) = d;
    B = gbd.report.doc.add(B, 'results', {b, paragraph('mass_text')});
end
[C, note] = gbd.agb.massRows(res);
if ~isempty(C)
    [b, d] = listed('accessory_mass', gbd.calc.shared.say('agb_mass_title'), note, {say('col_item'), say('col_value')}, C, ...
        'Widths', [70 30]);
    D(end + 1) = d;
    B = gbd.report.doc.add(B, 'results', b);
end
titles = struct('gearbox_3d', 'fig_3d', 'mass_breakdown', 'fig_mass', 'safety_factors', 'fig_safety', 'architectures', 'fig_arch');
for f = gbd.report.figures(res)
    B = gbd.report.doc.add(B, 'figures', drawing(res, f{1}, say(titles.(strrep(f{1}, '.png', '')))));
end
[b, d] = checkRows(res, 'design_checks');
D(end + 1) = d;
B = gbd.report.doc.add(B, 'checks', {paragraph('checks_text'), b});

% ---- what to do, and what is left out
W = gbd.report.designWarnings(res);
if isempty(W)
    B = gbd.report.doc.add(B, 'actions', paragraph('no_warning'));
else
    C = arrayfun(@(w) {both(['page_severity_' w.severity]), {w.msg_tr, w.msg_en}, {w.action_tr, w.action_en}}, ...
        W(:), 'UniformOutput', false);
    [b, d] = listed('design_warnings', say('warnings_title'), say('warnings_note'), ...
        {say('col_severity'), say('col_message'), say('col_remedy')}, vertcat(C{:}), 'Widths', [10 45 45]);
    [b.title_tr, b.title_en] = deal('');
    D(end + 1) = d;
    B = gbd.report.doc.add(B, 'actions', b);
end
K = gbd.report.designCoverage();
K = K(~strcmp({K.state}, 'supported'));
C = arrayfun(@(k) {{k.item_tr, k.item_en}, both(['calcdoc_covered_' k.state]), {k.reason_tr, k.reason_en}}, K(:), ...
    'UniformOutput', false);
if ~isempty(C)
    b = listed('x', {'', ''}, {'', ''}, {say('col_item'), say('col_state'), say('col_why')}, vertcat(C{:}), 'Widths', [34 16 50]);
    B = gbd.report.doc.add(B, 'limits', {paragraph('limits_text'), b});
end
B = gbd.report.doc.add(B, 'sources', referenceList(E));
end

function s = firstSentence(p)
% The first sentence of the purpose of a step; '–' for a step without a guide.
s = '–';
if ~isempty(p)
    s = regexp(p{1}, '^.*?[.?!](?=\s|$)', 'match', 'once');
    if isempty(s)
        s = p{1};
    end
end
end
