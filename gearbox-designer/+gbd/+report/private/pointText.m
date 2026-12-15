function s = pointText(x)
%POINTTEXT A number of the report: a decimal point and six significant digits.
%   s = pointText(x): trailing zeros dropped; whole numbers in full. Shared by
%   gbd.report.entryHtml and gbd.report.writeHtml.

if x == round(x)
    s = sprintf('%d', x);
else
    s = sprintf('%.*f', max(0, 5 - floor(log10(abs(x)))), x);
    s = regexprep(s, '(\.\d*?)0+$', '$1');
    s = regexprep(s, '\.$', '');
end
end
