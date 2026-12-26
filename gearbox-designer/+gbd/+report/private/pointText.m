function s = pointText(x, mode)
%POINTTEXT A number of the report: a decimal point and six significant digits.
%   s = pointText(x): trailing zeros dropped; whole numbers in full. Shared by
%   gbd.report.entryHtml and gbd.report.writeHtml.
%   s = pointText(x, mode): rounded in the direction mode of gbd.ui.fmt, 'down' (to the
%   lower value, below zero too) or 'up' for a bound; 'nearest' as without it.

if nargin > 1 && ~strcmp(mode, 'nearest')
    s = strrep(gbd.ui.fmt(x, 'en', 'Significant', 6, 'Round', mode), ',', '');
elseif x == round(x)
    s = sprintf('%d', x);
else
    s = sprintf('%.*f', max(0, 5 - floor(log10(abs(x)))), x);
    s = regexprep(s, '(\.\d*?)0+$', '$1');
    s = regexprep(s, '\.$', '');
end
end
