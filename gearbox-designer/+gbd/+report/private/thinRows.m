function keep = thinRows(T, most)
%THINROWS The rows of a long table that are shown in Excel, at most most of them.
%   keep = thinRows(T, most) is every row when T has at most most rows; otherwise every
%   k-th one, the first, the last, and for each column of numbers the rows of its largest
%   and smallest value, so that a peak between two kept rows is not lost. Shared by
%   gbd.report.writeData and gbd.report.readData.

n = height(T);
keep = (1:n).';
if n <= most
    return
end
peaks = [1; n];
for j = 1:width(T)
    x = T.(j);
    if isnumeric(x)
        [~, a] = max(x);
        [~, b] = min(x);
        peaks = [peaks; a; b]; %#ok<AGROW>
    end
end
step = ceil(n / max(1, most - numel(peaks)));
keep = unique([(1:step:n).'; peaks]);
end
