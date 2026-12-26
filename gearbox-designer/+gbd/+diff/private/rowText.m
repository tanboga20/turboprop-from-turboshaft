function t = rowText(v)
%ROWTEXT The numbers of a row, a stroke between them where the comma is the decimal mark.
%   Shared by gbd.diff.chain, sentences, tables and datasets.

t = cell(1, 2);
langs = {'tr', 'en'};
marks = {', ', ', '};
if any(v ~= round(v))
    marks{1} = ' / ';
end
for j = 1:2
    t{j} = strjoin(arrayfun(@(x) gbd.ui.fmt(x, langs{j}, 'Significant', 3), v, 'UniformOutput', false), marks{j});
end
end
