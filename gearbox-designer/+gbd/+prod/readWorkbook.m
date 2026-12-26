function R = readWorkbook(file)
%READWORKBOOK A production workbook back from its file.
%   R = gbd.prod.readWorkbook(file) reads a file of gbd.report.prodWorkbook, in either
%   language, which the names of its sheets tell. R has
%     lang     'tr' or 'en'
%     notes    the lines below the table of the summary, a string column
%   and a table for each sheet of gbd.prod.columns() under its id (R.summary, R.materials,
%   ..., R.sources), its variables the ids of gbd.prod.columns(id), found by their labels, so
%   the order of the columns is free: numbers as double, NaN for an empty cell; texts as
%   string, "" for an empty cell; states as their id. A table ends at the first empty row.
%   Error gbd:prod:workbook, naming the file and what is missing, for a file that lacks one of
%   the sheets or columns.

file = char(file);
try
    names = cellstr(sheetnames(file));
catch
    error('gbd:prod:workbook', '%s: not an Excel workbook.', file);
end
W = gbd.prod.columns();
R = struct('lang', '', 'notes', strings(0, 1));
for lang = {'tr', 'en'}
    if all(ismember({W.(['label_' lang{1}])}, names))
        R.lang = lang{1};
    end
end
if isempty(R.lang)
    error('gbd:prod:workbook', '%s: not a production workbook of the app, sheets of it are missing.', file);
end
states = {'pass', 'finding', 'not_evaluated', 'planned', 'skipped', 'missing', 'given'};
words = cellfun(@(s) gbd.ui.str(['production_state_' s], R.lang), states, 'UniformOutput', false);
for w = W
    sheet = w.(['label_' R.lang]);
    X = readcell(file, 'Sheet', sheet);
    blank = cellfun(@(c) isempty(c) || isscalar(c) && ismissing(c), X);
    last = find([all(blank, 2); true], 1) - 1;
    heads = X(1, :);
    heads(blank(1, :) | ~cellfun(@ischar, heads)) = {''};
    T = table();
    for c = gbd.prod.columns(w.id)
        j = find(strcmp(heads, c.(['label_' R.lang])), 1);
        if isempty(j)
            error('gbd:prod:workbook', '%s: the sheet %s has no column %s.', file, sheet, c.(['label_' R.lang]));
        end
        x = X(2:last, j);
        if strcmp(c.type, 'number')
            v = cellfun(@numberOf, x);
        else
            v = strings(size(x));
            for k = find(~blank(2:last, j)).'
                v(k) = string(x{k});
            end
        end
        if strcmp(c.type, 'state')
            [known, at] = ismember(v, words);
            v(known) = states(at(known));
        end
        T.(c.id) = v;
    end
    R.(w.id) = T;
    if strcmp(w.id, 'summary')
        rest = X(last + 1:end, 1);
        R.notes = string(rest(~blank(last + 1:end, 1)));
    end
end
end

function x = numberOf(c)
% A cell of a column of numbers: an infinite one is written as a text, any other text is NaN.
if isnumeric(c)
    x = double(c);
elseif ischar(c) && startsWith(c, '∞')
    x = Inf;
elseif ischar(c) && startsWith(c, {'-∞', '−∞'})
    x = -Inf;
else
    x = NaN;
end
end
