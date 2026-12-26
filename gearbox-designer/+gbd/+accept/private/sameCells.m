function [tf, where] = sameCells(C, X, lang)
%SAMECELLS Whether the cells X read back from a file are the cells C that were written.
%   Numbers may differ by a relative 1e-9 (a CSV file holds ten digits) and may be text with
%   the decimal mark of lang; empty and missing cells are the same, and rows or columns
%   without content at the end may be missing. where is the first cell that differs, [row
%   column], [] for none.

[n, m] = deal(max(size(C, 1), size(X, 1)), max(size(C, 2), size(X, 2)));
where = [];
for i = 1:n
    for j = 1:m
        if ~same(at(C, i, j), at(X, i, j), lang)
            where = [i j];
            tf = false;
            return
        end
    end
end
tf = true;
end

function c = at(C, i, j)
% The cell, '' for one that is empty, missing or not there.
c = '';
if i <= size(C, 1) && j <= size(C, 2)
    c = C{i, j};
end
if isempty(c) || (isscalar(c) && ~ischar(c) && ismissing(c))
    c = '';
elseif isstring(c)
    c = char(c);
end
end

function tf = same(a, b, lang)
if isnumeric(a) || islogical(a)
    if ischar(b)
        if strcmp(lang, 'tr')
            b = strrep(b, ',', '.');
        end
        b = str2double(b);
    end
    tf = isnumeric(b) && closeTo(double(a), double(b));
elseif ischar(b)
    plain = @(s) strtrim(regexprep(s, '[\s"]+', ' '));
    tf = strcmp(plain(a), plain(b));
else
    tf = false;
end
end
