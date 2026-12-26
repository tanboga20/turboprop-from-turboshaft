function [s, cls] = valueHtml(v, nf)
%VALUEHTML A table value as HTML: numbers (scalar, vector, matrix) or text.
%   [s, cls] = valueHtml(v, nf): text is HTML-escaped, class 'txt'; numbers are written
%   with numHtml and nf (pointText, or the format of the app's language), a row in
%   brackets with spaces, the rows of a matrix separated by '; ', class 'num'; an empty
%   number is '[]'. Shared by gbd.report.entryHtml and gbd.report.writeHtml.

if ischar(v) || isstring(v)
    s = esc(char(v));
    cls = 'txt';
    return
end
cls = 'num';
v = double(v);
if isempty(v)
    s = '[]';
elseif isscalar(v)
    s = numHtml(v, nf);
else
    rows = cell(1, size(v, 1));
    for r = 1:size(v, 1)
        rows{r} = strjoin(arrayfun(@(x) numHtml(x, nf), v(r, :), 'UniformOutput', false), ' ');
    end
    s = ['[' strjoin(rows, '; ') ']'];
end
end
