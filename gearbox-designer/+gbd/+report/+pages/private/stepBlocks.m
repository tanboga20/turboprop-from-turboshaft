function blocks = stepBlocks(e, no, ids)
%STEPBLOCKS A step of the calculation of a design as blocks of a report.
%   blocks = stepBlocks(e, no, ids) for the trace entry e, step number no, ids the ids of
%   the steps in order: its heading, the parts of its guide (gbd.trace.guide) as they are
%   written, its formula under the method, its inputs and its outputs. Where the guide names
%   a later step by its id and title, the title stays.

blocks = {gbd.report.doc.text(sprintf('%d. %s', no, e.title_tr), sprintf('%d. %s', no, e.title_en), 'Style', 'heading')};
parts = {'purpose', 'method', 'design', 'meaning', 'next', 'assumptions'};
shown = false;                                      % the formula, once
for p = parts
    [tr, en] = deal(e.guide_tr.(p{1}), e.guide_en.(p{1}));
    n = min(numel(tr), numel(en));
    if n == 0
        continue
    end
    if ~strcmp(p{1}, 'purpose')
        head = both(['html_guide_' p{1}]);
        blocks{end + 1} = gbd.report.doc.text(head{:}, 'Style', 'note'); %#ok<AGROW>
        blocks{end + 1} = gbd.report.doc.text(joined(tr, ids), joined(en, ids)); %#ok<AGROW>
    else
        blocks = [blocks, cellfun(@(a, b) gbd.report.doc.text(a, b), joined(tr(1:n), ids), joined(en(1:n), ids), 'UniformOutput', false)]; %#ok<AGROW>
    end
    if strcmp(p{1}, 'method') && ~isempty(e.formula_tex)
        blocks{end + 1} = gbd.report.doc.formula({e.formula_tex, e.formula_tex}, 'TeX'); %#ok<AGROW>
        shown = true;
    end
end
if ~shown && ~isempty(e.formula_tex)
    blocks{end + 1} = gbd.report.doc.formula({e.formula_tex, e.formula_tex}, 'TeX');
end
blocks{end + 1} = valuesTable(e);
if ~isempty(e.reference_tr)
    source = strcat(say('source'), {' '}, referenceOf(e, ids));
    blocks{end + 1} = gbd.report.doc.text(source{:}, 'Style', 'note');
end
end

function c = joined(c, ids)
% The items of a guide part, their relations on lines of their own, without the ids of steps
% whose titles follow in parentheses. A step has the id mass, so a word before a symbol, as in
% "mass (m_d,in)", stays: a title begins with a capital letter and holds no underscore.
id = strjoin(regexptranslate('escape', ids), '|');
c = cellfun(@(s) regexprep(strjoin(strtrim(splitlines(s)), newline), ...
    ['(?<![\w.])(?:' id ')(?:(?:, | ve | and )(?:' id '))* \(([A-ZÇĞİÖŞÜ][^()_]{2,})\)'], '$1'), reshape(c, 1, []), 'UniformOutput', false);
end

function b = valuesTable(e)
% What went in and what came out, the outputs last.
C = cell(0, 4);
for side = {'inputs', 'outputs'}
    T = e.(side{1});
    for k = 1:height(T)
        v = T.value{k};
        if (isnumeric(v) || islogical(v)) && all(isnan(double(v(:))))
            v = {'–', '–'};
        elseif isnumeric(v) || islogical(v)
            v = both(@(lang) gbd.ui.valueText(double(v(:).'), lang));
        end
        C(end + 1, :) = {say(['col_' side{1}]), nameOf(T.name{k}), v, T.unit{k}}; %#ok<AGROW>
    end
end
W = struct('id', {'side', 'name', 'value', 'unit'}, 'label_tr', '', 'label_en', '', ...
    'type', {'group', 'text', 'number', 'text'}, 'width', {[], 40, 40, 20});
heads = {say('col_side'), say('col_quantity'), say('col_value'), say('col_unit')};
for j = 1:4
    [W(j).label_tr, W(j).label_en] = heads{j}{:};
end
b = gbd.report.doc.table(C, W);
end
