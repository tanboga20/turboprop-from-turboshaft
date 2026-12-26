function [T, S, N] = readBom(file)
%READBOM A bill of materials back from a file of gbd.cad.writeBom.
%   [T, S, N] = gbd.cad.readBom(file), file a .csv or .xlsx in either language, which the
%   headings tell. Masses in kg.
%     T   the parts list: the columns of gbd.cad.bom that the files hold (up to file), and
%         the ids make_buy_id and mfg_id from their words
%     S   lang; from a workbook also pieces, cad_kg, readback_kg, model_kg and
%         difference_kg, NaN for a total left blank, and the text beside each in
%         pieces_note, cad_note, readback_note, model_note and difference_note
%     N   the product tree as gbd.cad.bomTree gives it; [] for a CSV file, which has none
%   An empty cell is NaN in a column of numbers and "" in one of texts. Numbers in a CSV
%   file have ten significant digits.
%   Error gbd:cad:bomFile for a file that is no bill of materials of the app.

file = char(file);
book = endsWith(file, '.xlsx', 'IgnoreCase', true);
if book
    sheets = sheetnames(file);
    X = readcell(file, 'Sheet', sheets(1));
else
    X = csvCells(file);
end
lang = '';
for l = {'tr', 'en'}
    [~, heads] = bomColumns('list', l{1});
    if size(X, 2) >= numel(heads) && all(cellfun(@(c, h) isequal(c, h), X(1, 1:numel(heads)), heads)) ...
            && (~book || isequal(cellstr(sheets).', sheetsOf(l{1})))
        lang = l{1};
    end
end
if isempty(lang)
    error('gbd:cad:bomFile', 'No bill of materials of the app: %s.', file);
end
blank = [all(cellfun(@isBlank, X), 2); true];
last = find(blank, 1) - 1;
T = tableOf(X(2:last, :), 'list', lang);
T.make_buy_id = idOf(T.make_buy, 'cadbom_make_', {'make', 'buy'}, lang);
T.mfg_id = idOf(T.mfg_type, 'cadbom_type_', {'forged', 'bar', 'casting', 'bought', 'tube'}, lang);
T.mfg_id(T.mfg_id == "tube") = "bar";                    % its word in the list, see gbd.cad.bom
S = struct('lang', lang);
N = [];
if ~book
    return
end
for total = {'pieces', 'cad', 'readback', 'model', 'difference'}
    row = find(cellfun(@(c) isequal(c, gbd.ui.str(['cadbom_total_' total{1}], lang)), X(:, 1)), 1);
    if isempty(row)
        error('gbd:cad:bomFile', 'The totals of the bill of materials are incomplete: %s.', file);
    end
    field = [total{1} '_kg'];
    if strcmp(total{1}, 'pieces')
        field = 'pieces';
    end
    S.(field) = numberOf(X{row, 2}, '.');
    S.([total{1} '_note']) = char(textOf(X{row, 4}));
end
X = readcell(file, 'Sheet', sheets(2));
N = tableOf(X(2:end, :), 'tree', lang);
end

function names = sheetsOf(lang)
names = {gbd.ui.str('cadbom_sheet_list', lang), gbd.ui.str('cadbom_sheet_tree', lang)};
end

function X = csvCells(file)
% The cells of the CSV file as texts, an empty one missing.
opts = delimitedTextImportOptions('NumVariables', numel(bomColumns('list', 'tr')), 'Delimiter', ';', ...
    'Encoding', 'UTF-8', 'DataLines', [1 Inf], 'ExtraColumnsRule', 'ignore', 'EmptyLineRule', 'read');
opts = setvartype(opts, 'string');
opts = setvaropts(opts, opts.VariableNames, 'WhitespaceRule', 'preserve', 'EmptyFieldRule', 'auto');
s = table2array(readtable(file, opts));
if ~isempty(s)
    s(1) = erase(s(1), char(65279));       % the byte order mark
end
X = cell(size(s));
for k = 1:numel(s)
    X{k} = missing;
    if ~ismissing(s(k))
        X{k} = char(s(k));
    end
end
end

function T = tableOf(X, which, lang)
% The rows X as a table with the variables of the columns.
[names, heads, numeric] = bomColumns(which, lang);
mark = '.';
if strcmp(lang, 'tr')
    mark = ',';
end
T = table();
for j = 1:numel(names)
    if numeric(j)
        T.(names{j}) = cellfun(@(c) numberOf(c, mark), X(:, j));
    else
        s = strings(size(X, 1), 1);
        for k = 1:numel(s)
            s(k) = textOf(X{k, j});
        end
        T.(names{j}) = s;
    end
end
T.Properties.VariableDescriptions = heads;
end

function x = numberOf(c, mark)
% A cell as a number, a text by its decimal mark; NaN for an empty cell.
if isnumeric(c)
    x = double(c);
elseif ischar(c)
    x = str2double(strrep(c, mark, '.'));
else
    x = NaN;
end
end

function s = textOf(c)
s = "";
if ~isBlank(c)
    s = string(c);
end
end

function yes = isBlank(c)
yes = isempty(c) || (isscalar(c) && ismissing(c));
end

function ids = idOf(words, prefix, all, lang)
% The ids behind the words of a column.
ids = strings(size(words));
for id = all
    ids(words == gbd.ui.str([prefix id{1}], lang)) = id{1};
end
end
