function X = prodSheets(Q, lang)
%PRODSHEETS The tables of a production plan as the cells of worksheets.
%   X = gbd.report.prodSheets(Q, lang) lays out the production plan Q (gbd.prod.plan) in lang,
%   'tr' or 'en', as a 1x9 struct array, one element per sheet in the order of
%   gbd.prod.columns():
%     name    the name of the sheet
%     cells   the labels of the columns (gbd.prod.columns) in row 1 and the rows of
%             gbd.prod.rows from row 2 on
%   The first column of each sheet is the number of the part. Numbers are number cells
%   (double), a number that is not known an empty cell ([]): an item without a price has an
%   empty price and cost and the state 'eksik' / 'missing'. An infinite number is text, ∞
%   with its reason (gbd.ui.valueText); a state is its word (production_state_<state>), an
%   empty text an empty cell.
%   Below the table of the summary, after an empty row, stand the notes of the plan, a line
%   each in the first column: the sentence that it is a preliminary output, project and
%   design, why the total cost is empty, where the prices come from, and what lies outside the
%   scope. gbd.prod.readWorkbook stops at the empty row.
%   Error gbd:report:lang for a language other than 'tr' and 'en'.

lang = checkLang(lang);
W = gbd.prod.columns();
X = struct('name', {W.(['label_' lang])}, 'cells', []);
for k = 1:numel(W)
    c = gbd.prod.columns(W(k).id);
    C = gbd.prod.rows(Q, W(k).id, lang);
    for j = 1:numel(c)
        C(:, j) = cellfun(@(v) cellOf(v, c(j).type, lang), C(:, j), 'UniformOutput', false);
    end
    X(k).cells = [{c.(['label_' lang])}; C];
end
notes = notesOf(Q, lang, X);
own = X(1).cells;
X(1).cells = [own; cell(1, size(own, 2)); notes, cell(numel(notes), size(own, 2) - 1)];
end

function v = cellOf(v, type, lang)
% A value of gbd.prod.rows as a cell of the sheet.
if strcmp(type, 'state')
    v = gbd.ui.str(['production_state_' v], lang);
elseif isempty(v) || isnumeric(v) && isnan(v)
    v = [];
elseif isnumeric(v) && isinf(v)
    v = gbd.ui.valueText(v, lang);
end
end

function n = notesOf(Q, lang, X)
% The notes below the summary as a column of texts.
say = @(id) gbd.ui.str(['prodsheet_book_' id], lang);
n = {gbd.ui.str('production_disclaimer', lang)};
if ~isempty(Q.project)
    n{end + 1} = [say('project') ': ' Q.project];
end
if ~isempty(Q.design_line)
    n{end + 1} = gbd.ui.prose(sprintf(gbd.ui.str('prodsheet_design', lang), gbd.ui.fmtNumbers(Q.design_line, lang)), 'plain');
end
if ~isempty(Q.total.missing)
    n{end + 1} = sprintf(say('no_total'), gbd.ui.fmt(numel(Q.total.missing), lang), X(8).name);
end
if ~isempty(Q.total.(['label_' lang]))
    n{end + 1} = sprintf(say('label'), Q.total.(['label_' lang]));
end
if Q.total.assumed > 0
    n{end + 1} = sprintf(say('assumed'), gbd.ui.fmt(Q.total.assumed, lang), X(7).name);
end
for u = reshape(Q.uncovered, 1, [])
    why = regexprep(u.(['reason_' lang]), '\.$', '');       % the line ends with its own full stop
    n{end + 1} = sprintf(say('scope'), u.(['name_' lang]), why); %#ok<AGROW>
end
n{end + 1} = say('empty');
n = n(:);
end
