function s = symbolText(tex)
%SYMBOLTEXT A symbol as plain text, for a table cell, a copied line or a file.
%   s = gbd.ui.symbolText(tex) is the symbol tex (a TeX symbol or a trace symbol, as
%   gbd.ui.symbolHtml reads it) without markup: Greek letters as characters, the digits
%   of a subscript or superscript as their small Unicode characters, the letters of a
%   subscript run on (\tau_{eq}: τeq, d_2: d₂, x^2: x²); '' for ''.
%   The tool pages show their symbols in their tables with it, and the calculation
%   sheet of a tool (gbd.report.calcSheet: its CSV and its Excel sheet) writes them
%   with it, so the screen and the files show a symbol the same way.

html = gbd.ui.symbolHtml(tex);
[parts, tags] = regexp(html, '<(sub|sup)>([^<]*)</\1>', 'split', 'tokens');
s = parts{1};
for k = 1:numel(tags)
    small = tags{k}{2};
    if strcmp(tags{k}{1}, 'sub')
        digits = char(8320:8329);
    else
        digits = char([8304 185 178 179 8308:8313]);
    end
    isDigit = small >= '0' & small <= '9';
    small(isDigit) = digits(small(isDigit) - '0' + 1);
    s = [s small parts{k + 1}]; %#ok<AGROW>
end
s = regexprep(s, '<[^>]*>', '');
for e = {'&lt;', '<'; '&gt;', '>'; '&quot;', '"'; '&#39;', ''''; '&amp;', '&'}'
    s = strrep(s, e{1}, e{2});
end
end
