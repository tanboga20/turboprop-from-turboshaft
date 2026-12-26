function [B, D] = failure(res, F)
%FAILURE The report and the data of the page "Failure analysis".
%   [B, D] = gbd.report.pages.failure(res, F) for a design (gbd.run) and its analysis F
%   (gbd.failure.analysis): what a single failure of each part can do, the chain of causes of a loss of
%   power, every failure with what prevents it, what critical parts need, the classes of the effects,
%   failures in service and published removal rates, as a document and as data sets.

T = @(key) gbd.calc.shared.say(['failure_' key]);
B = start('design.failure', gbd.failure.answer(F), '', {T('doc_purpose'), T('doc_note')});
name = both(@(lang) gbd.arch.byCode(res.catalog, res.arch).describe(res.R.best, lang).name);
B = gbd.report.doc.add(B, 'inputs', gbd.report.doc.text(name{:}));
key = 'answer_none';
if ~isempty(F.tier)
    key = ['answer_' F.tier];
end
t = T(key);
B = gbd.report.doc.add(B, 'method', gbd.report.doc.text(t{:}));

[b, D] = rows('failure_single', 'head_single', 'answer_why', @(lang) gbd.failure.singleCells(F, lang), [24 19 19 19 19]);
B = gbd.report.doc.add(B, 'results', b);
B = gbd.report.doc.add(B, 'figures', gbd.report.doc.figure(@(ax, lang) gbd.failure.drawTree(ax, F.tree, lang), ...
    T('head_tree'), T('head_tree_text')));
b = rows('failure_modes', 'head_table', 'doc_note', @(lang) gbd.failure.cells(F, lang, 'short'), [12 22 24 17 25]);
B = gbd.report.doc.add(B, 'checks', b);
[~, d] = rows('failure_modes', 'head_table', 'doc_note', @(lang) gbd.failure.cells(F, lang), []);
D = [D, d];

b = rows('failure_critical', 'head_critical', 'head_critical_text', @(lang) table(gbd.failure.data('critical'), ...
    {'title', 'text', 'source'}, {'col_part', 'col_meaning', 'col_source'}, lang), [18 48 34]);
B = gbd.report.doc.add(B, 'actions', b);
b = rows('failure_levels', 'head_levels', 'head_levels_text', @(lang) table(gbd.failure.data('levels'), ...
    {'name', 'text', 'limit', 'source'}, {'col_class', 'col_meaning', 'col_limit', 'col_source'}, lang), [12 32 28 28]);
B = gbd.report.doc.add(B, 'appendix', b);
b = rows('failure_cases', 'head_cases', 'head_cases_text', @(lang) table(struct2table(F.cases, 'AsArray', true), ...
    {'title', 'what', 'learn', 'source'}, {'col_mode', 'col_then', 'col_learn', 'col_source'}, lang), [16 32 32 20]);
B = gbd.report.doc.add(B, 'appendix', b);
[b, d] = rows('failure_rates', 'head_rates', 'head_rates_text', @rates, [24 18 38 20]);
B = gbd.report.doc.add(B, 'appendix', b);
D = [D, d];
for k = {'no_probability', 'open_crack', 'open_agb', 'open_engine'}
    t = T(k{1});
    B = gbd.report.doc.add(B, 'appendix', gbd.report.doc.text(t{:}));
end
end

function [b, d] = rows(id, title, note, make, widths)
% A table made for each language (headings in its first row) as a block and a data set.
[tr, en] = deal(make('tr'), make('en'));
pair = cellfun(@(a, c) {a, c}, tr, en, 'UniformOutput', false);
more = {};
if ~isempty(widths)
    more = {'Widths', widths};
end
[b, d] = listed(id, gbd.calc.shared.say(['failure_' title]), gbd.calc.shared.say(['failure_' note]), pair(1, :), pair(2:end, :), more{:});
end

function C = table(T, columns, heads, lang)
C = cellfun(@(h) gbd.ui.str(['failure_' h], lang), heads, 'UniformOutput', false);
for k = 1:height(T)
    C(end + 1, :) = cellfun(@(c) char(string(T.([c '_' lang])(k))), columns, 'UniformOutput', false); %#ok<AGROW>
end
end

function C = rates(lang)
T = gbd.failure.data('removal_rates');
C = table(T, {'name', 'name', 'text', 'source'}, {'col_rate', 'col_value', 'col_meaning', 'col_source'}, lang);
for k = 1:height(T)
    C{1 + k, 2} = gbd.failure.rateText(T(k, :), lang);
end
end
