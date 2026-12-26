function [S, W] = readShop(file)
%READSHOP The price list of a shop from a CSV or text file, as Excel saves it.
%   [S, W] = gbd.prod.readShop(file)
%     S   a table with item (string), price (NaN for an empty cell) and source (string)
%     W   what could not be read, a gbd.calc.warn list: each names the row of the file (the
%         headings are row 1) and says what to write. Such a price is NaN in S, never guessed
%
%   The file has the headings of gbd.prod.writeShop in Turkish or English, in any order; the
%   columns of the code and the price are needed. It may be UTF-8, with or without a byte order
%   mark, UTF-16 with one, or Windows-1254; the cells are separated by ';' or a tab.
%   A price is read by its own form, not by the language: 1.650,50 and 1,650.50 are 1650.5,
%   1650,5 is 1650.5. A price that reads two ways, as 1.650, is refused with both readings.
%   Also refused: text, a number below 0. Of an item with two rows the first counts. A code that
%   is no item of the app is kept, with a warning.
%   Error gbd:prod:shop for a file that cannot be opened or has no such headings.

fid = fopen(file, 'r');
if fid < 0
    error('gbd:prod:shop', 'The price list cannot be opened: %s.', char(file));
end
bytes = fread(fid, Inf, '*uint8').';
fclose(fid);
X = cellsOf(decoded(bytes));
names = shopColumns();
at = zeros(1, numel(names));
for k = 1:numel(names)
    for lang = {'tr', 'en'}
        i = [];
        if ~isempty(X)
            i = find(strcmpi(strtrim(X(1, :)), gbd.ui.str(['cost_shop_' names{k}], lang{1})), 1);
        end
        if at(k) == 0 && ~isempty(i)
            at(k) = i;
        end
    end
end
if any(at([1 4]) == 0)
    error('gbd:prod:shop', 'No price list: the headings %s and %s are not in the first row of %s.', ...
        gbd.ui.str('cost_shop_item', 'en'), gbd.ui.str('cost_shop_price', 'en'), char(file));
end

W = gbd.calc.warn();
S = table(strings(0, 1), zeros(0, 1), strings(0, 1), 'VariableNames', {'item', 'price', 'source'});
known = gbd.prod.data('rates').item;
for k = 2:size(X, 1)
    row = strtrim(X(k, :));
    if all(cellfun(@isempty, row))
        continue
    end
    item = row{at(1)};
    [price, why, reading] = readPrice(row{at(4)});
    source = "";
    if at(5) > 0
        source = string(row{at(5)});
    end
    if isempty(item)
        note('no_item', '', k);
        continue
    elseif any(S.item == item)
        note('twice', item, k, item);
        continue
    elseif ~any(known == item) && isempty(regexp(item, '^(material|bearing)_\w+$', 'once'))
        note('unknown', item, k, item);
    end
    if ~isempty(why)
        note(why, item, k, item, row{at(4)}, reading{:});
    end
    S(end + 1, :) = {string(item), price, source}; %#ok<AGROW>
end

    function note(code, item, varargin)
        W(end + 1) = gbd.calc.warn(['shop_' code], item, 'warning', ...
            gbd.calc.shared.say(['cost_shop_' code '_msg'], sprintf('%d', varargin{1}), varargin{2:end}), ...
            gbd.calc.shared.say(['cost_shop_' code '_action'], varargin{4:end}));
    end
end

function [x, why, reading] = readPrice(s)
% A price as a number; why it cannot be read, and the two readings of an unclear one, each as
% {tr, en} text without grouping.
x = NaN;
why = '';
reading = {};
s = regexprep(s, '[\s\x{00A0}\x{202F}]', '');
if isempty(s)
    return
end
digits = @(t) str2double(strrep(t, ',', '.'));
if ~isempty(regexp(s, '^[1-9]\d{0,2}[.,]\d{3}$', 'once'))
    why = 'unclear';
    whole = regexprep(s, '[.,]', '');
    reading = {whole, {strrep(s, '.', ','), strrep(s, ',', '.')}};
    reading{2} = regexprep(reading{2}, '0+$', '');
    reading{2} = regexprep(reading{2}, '[.,]$', '');
    if strcmp(reading{2}{1}, regexprep(s, '[.,].*$', ''))
        reading{2} = {[reading{2}{1} ',0'], [reading{2}{2} '.0']};
    end
    if ~isempty(regexp(reading{2}{1}, ',\d{3}$', 'once'))
        reading{2} = strcat(reading{2}, '0');                         % else it is unclear again
    end
elseif ~isempty(regexp(s, '^\d+([.,]\d+)?$', 'once'))
    x = digits(s);
elseif ~isempty(regexp(s, '^\d{1,3}(\.\d{3})+,\d+$|^\d{1,3}(\.\d{3}){2,}$', 'once'))
    x = digits(strrep(s, '.', ''));
elseif ~isempty(regexp(s, '^\d{1,3}(,\d{3})+\.\d+$|^\d{1,3}(,\d{3}){2,}$', 'once'))
    x = digits(strrep(s, ',', ''));
else
    why = 'number';
end
end

function s = decoded(b)
% The text of the bytes: by the byte order mark, else UTF-8 where it is valid, else
% Windows-1254, the code page of a Turkish Windows.
if numel(b) > 1 && isequal(b(1:2), uint8([255 254]))
    s = native2unicode(b(3:end), 'UTF-16LE');
    return
end
if numel(b) > 2 && isequal(b(1:3), uint8([239 187 191]))
    b = b(4:end);
end
s = native2unicode(b, 'UTF-8');
if ~isequal(unicode2native(s, 'UTF-8'), b)
    s = native2unicode(b, 'windows-1254');
end
end

function X = cellsOf(s)
% The cells of the text, '' for an empty one; a quoted cell may hold separators and lines.
X = cell(0, 1);
if isempty(s)
    return
end
head = regexp(s, '^[^\r\n]*', 'match', 'once');
mark = ';';
if count(head, sprintf('\t')) > count(head, ';')
    mark = sprintf('\t');
end
cells = regexp([s newline], ['("(?:[^"]|"")*"|[^' mark '\r\n]*)(' mark '|\r\n|\n|\r)'], 'tokens');
[row, col] = deal(1);
for c = cells
    t = c{1}{1};
    if numel(t) > 1 && t(1) == '"' && t(end) == '"'
        t = strrep(t(2:end - 1), '""', '"');
    end
    X{row, col} = t;
    col = col + 1;
    if ~strcmp(c{1}{2}, mark)
        row = row + 1;
        col = 1;
    end
end
X(cellfun(@isempty, X)) = {''};
end
