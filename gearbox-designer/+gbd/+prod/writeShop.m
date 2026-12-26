function writeShop(file, S, lang)
%WRITESHOP The price list of the shop as a CSV file.
%   gbd.prod.writeShop(file, S, lang) writes the table S (item, price and source, as
%   gbd.prod.readShop gives it) in the language lang, 'tr' or 'en', for Excel: ';' between the
%   cells, UTF-8 with a byte order mark, the decimal mark of the language, no grouping of
%   thousands. The columns: code (item), name, unit, price and source. Name and unit are those
%   of S (name_tr, name_en and unit) where it has them, else of the general model; they help
%   the reader and are not read back. A missing price is an empty cell.
%   A price is written so that it reads one way only: 1,234 becomes 1,2340.
%   Error gbd:io:write when the file cannot be written.

T = gbd.prod.data('rates');
names = shopColumns();
C = cell(height(S) + 1, numel(names));
for k = 1:numel(names)
    C{1, k} = gbd.ui.str(['cost_shop_' names{k}], lang);
end
for k = 1:height(S)
    g = T(T.item == string(S.item(k)), :);
    if all(ismember({'name_tr', 'name_en', 'unit'}, S.Properties.VariableNames))
        g = S(k, :);
    end
    C{k + 1, 1} = char(S.item(k));
    if ~isempty(g)
        C{k + 1, 2} = char(string(g.(['name_' lang])));
        C{k + 1, 3} = gbd.ui.str(['production_unit_' char(string(g.unit))], lang);
    end
    C{k + 1, 4} = priceText(S.price(k), lang);
    source = string(S.source(k));
    if ~ismissing(source)
        C{k + 1, 5} = char(source);
    end
end
gbd.io.writeCsv(file, C, lang);
end

function s = priceText(x, lang)
% The shortest decimal text that gives x back.
s = '';
if isnan(x)
    return
end
for n = 0:17
    s = sprintf('%.*f', n, x);
    if str2double(s) == x
        break
    end
end
if ~isempty(regexp(s, '^[1-9]\d{0,2}\.\d{3}$', 'once'))
    s = [s '0'];                           % 1.234 reads as 1234 too
end
if strcmp(lang, 'tr')
    s = strrep(s, '.', ',');
end
end
