function t = readableTable(t)
%READABLETABLE A table input as a reader sees it, for the reports and the data files.
%   t = gbd.report.readableTable(t) leaves out the blank rows, which are for entries of the
%   user's own (one stays when all are blank), and gives each cell of a column of words
%   (gbd.ui.columnWords) as {tr, en}, the words the page shows. Labels and units stay.

blank = true(height(t), 1);
for j = 1:width(t)
    x = t.(j);
    if isnumeric(x) || islogical(x)
        blank = blank & isnan(double(x));
    else
        blank = blank & strlength(strtrim(string(x))) == 0;
    end
end
if all(blank) && ~isempty(blank)
    blank(1) = false;
end
t = t(~blank, :);
for j = 1:width(t)
    if iscellstr(t.(j)) %#ok<ISCLSTR>
        t.(j) = arrayfun(@(i) {gbd.ui.cellWord(t, i, j, 'tr'), gbd.ui.cellWord(t, i, j, 'en')}, (1:height(t)).', ...
            'UniformOutput', false);
    end
end
end
