function file = prodWorkbook(file, Q, lang)
%PRODWORKBOOK The Excel workbook of a production plan.
%   file = gbd.report.prodWorkbook(file, Q, lang) writes the nine sheets of
%   gbd.report.prodSheets(Q, lang) to the .xlsx file and returns its path. Excel need not be
%   installed. An earlier file of that name is replaced whole or not at all
%   (gbd.io.writeAtomic). On every sheet the row of labels stays in place while scrolling and
%   can filter the table, long texts wrap, the state of a row has its color, and the print is
%   A4 across, as wide as the page, with the labels on every page and the sentence that the
%   plan is a preliminary output at its foot. The same plan gives the same file.
%   gbd.prod.readWorkbook reads it back.
%   Errors: gbd:report:lang, and gbd:io:write when the file cannot be written.

lang = checkLang(lang);
X = gbd.report.prodSheets(Q, lang);
W = gbd.prod.columns();
FIXED = {'mass_kg', 'time_min', 'time_lo', 'time_hi', 'cost', 'cost_lo', 'cost_hi', 'price', 'amount', ...
    'main_min', 'aux_min', 'setup_min', 'lo_min', 'hi_min'};
COLOR = {'finding', 'bad'; 'missing', 'bad'; 'not_evaluated', 'open'; 'pass', 'good'; 'given', 'good'};
for k = 1:numel(X)
    c = gbd.prod.columns(W(k).id);
    C = X(k).cells;
    style = repmat({'text'}, size(C));
    style(1, :) = {'head'};
    for j = 1:numel(c)
        if any(strcmp(c(j).id, FIXED))
            style(2:end, j) = {'fixed'};
        elseif strcmp(c(j).type, 'number')
            style(2:end, j) = {'number'};
        elseif strcmp(c(j).type, 'state')
            for i = 1:size(COLOR, 1)
                style(strcmp(cellfun(@textOf, C(:, j), 'UniformOutput', false), ...
                    gbd.ui.str(['production_state_' COLOR{i, 1}], lang)), j) = COLOR(i, 2);
            end
        end
    end
    rows = size(C, 1);                     % the table without the notes below it
    blank = find(all(cellfun(@isempty, C), 2), 1);
    if ~isempty(blank)
        rows = blank - 1;
        style(blank:end, :) = {'note'};
        total = style(blank - 1, :);
        total(~ismember(total, {'number', 'fixed'})) = {'text'};
        style(blank - 1, :) = strcat('strong', total);
    end
    X(k).style = style;
    X(k).rows = rows;
end
page = gbd.ui.str('prodsheet_page', lang);
foot = gbd.ui.str('production_disclaimer', lang);
gbd.io.writeAtomic(file, @(tmp) writeBook(tmp, X, foot, page));
file = char(file);
end

function s = textOf(c)
s = '';
if ischar(c)
    s = c;
end
end
