function [blocks, d, rest] = inputRows(values, sources, id, short)
%INPUTROWS The inputs of a design by step: value, unit and where each comes from.
%   [blocks, d] = inputRows(values, sources, id) for the values and sources of the parameters
%   (gbd.params.Registry): the inputs that have a value as a table, the names of those left
%   blank under it, and all of them as a data set of that id. A derived value says that it is
%   computed. A long source (the library and its document) is one word in the table and
%   stands whole in the data set and in the blocks rest.
%   [blocks, d, rest] = inputRows(values, sources, id, true) keeps the main inputs (the first
%   step) in the table; the blocks rest, for the appendix, hold the others too.

if nargin < 4
    short = false;
end
defs = gbd.params.definitions();
defs = defs(isfield(values, {defs.id}));
C = cell(numel(defs), 5);
blank = false(1, numel(defs));
for k = 1:numel(defs)
    e = defs(k);
    v = values.(e.id);
    blank(k) = isempty(v) || (isnumeric(v) && all(isnan(double(v))));
    if blank(k)
        shown = {'–', '–'};
    elseif ischar(v) || isstring(v)
        shown = both(@(lang) gbd.ui.choiceName(e.id, char(v), lang));
    else
        shown = both(@(lang) strjoin(arrayfun(@(x) gbd.ui.fmt(x, lang), double(v(:).'), 'UniformOutput', false), '; '));
    end
    from = both('calcdoc_origin_empty');
    if strcmp(e.kind, 'derived')
        from = both('pagedoc_from_computed');
    elseif isfield(sources, e.id) && ~isempty(sources.(e.id))
        from = both(@(lang) sourceOf(sources.(e.id), lang));
    end
    C(k, :) = {both(sprintf('ui_step%d', e.step)), {e.label_tr, e.label_en}, shown, e.unit, from};
end
[~, d] = tableOf(C, id);
long = cellfun(@(t) contains(t{1}, ':'), C(:, 5).');
whole = C(:, 5);
C(long, 5) = cellfun(@(t) regexprep(t, ':.*$', ''), C(long, 5), 'UniformOutput', false);
main = ~blank & (~short | strcmp({defs.kind}, 'driver'));
blocks = {paragraph('inputs_intro')};
if any(main)
    blocks{end + 1} = tableOf(C(main, :), id);
end
rest = {};
if any(long)
    blocks{end + 1} = paragraph('inputs_sources');
end
left = ~blank & ~main;
if any(left)
    blocks{end + 1} = paragraph('inputs_rest');
    rest = {heading('inputs_rest_title'), tableOf(C(left, :), id)};
end
if any(blank)
    names = cellfun(@(j) strjoin(cellfun(@(t) ['“' t{j} '”'], C(blank, 2).', 'UniformOutput', false), ', '), {1, 2}, ...
        'UniformOutput', false);
    t = say('inputs_blank', names);
    note = gbd.report.doc.text(t{:}, 'Style', 'note');
    if short
        rest{end + 1} = note;
    else
        blocks{end + 1} = note;
    end
end
if any(long)                                        % each source once, with its inputs
    at = find(long);
    [names, ~, k] = unique(cellfun(@(t) t{1}, whole(at), 'UniformOutput', false), 'stable');
    S = cell(numel(names), 2);
    for j = 1:numel(names)
        of = at(k == j);
        S(j, :) = {whole{of(1)}, arrayfun(@(i) strjoin(cellfun(@(t) t{i}, C(of, 2).', 'UniformOutput', false), ', '), ...
            1:2, 'UniformOutput', false)};
    end
    named = listed(id, say('inputs_sources_title'), {'', ''}, {say('col_source'), say('col_inputs_of')}, S, 'Widths', [60 40]);
    rest{end + 1} = named;
end
end

function s = sourceOf(source, lang)
% The source of a value for a reader without the app: the earlier study in words, no name of
% its files.
s = gbd.ui.prose(gbd.report.sourceText(source, lang), 'plain');
s = regexprep(s, '\s*\(\w+\.m, \w+\)', '');
s = regexprep(s, 'turboprop-from-turboshaft(?: (?:adım|step) [\d.]+)?', gbd.ui.str('pagedoc_from_study', lang));
end

function [b, d] = tableOf(C, id)
[b, d] = listed(id, say('inputs_title'), say('inputs_note'), {say('col_step'), say('col_input'), say('col_value'), ...
    say('col_unit'), say('col_from')}, C, 'Origin', 'input');
[b.title_tr, b.title_en] = deal('');                % the section has its own heading
b.W(1).type = 'group';
widths = {[], 36, 24, 9, 31};
[b.W.width] = widths{:};
end

function b = heading(key)
t = say(key);
b = gbd.report.doc.text(t{:}, 'Style', 'heading');
end
