function s = plainText(html)
%PLAINTEXT The text of a part of the manual as a reader sees it, without its code font.

s = regexprep(html, '<(style|code)[^>]*>.*?</\1>', '');
s = regexprep(s, 'src="data:[^"]*"', '');
s = regexprep(s, '</?(p|li|tr|td|th|h\d|div|br|table)[^>]*>', newline);
s = regexprep(s, '<[^>]*>', '');
for e = {'&lt;', '<'; '&gt;', '>'; '&quot;', '"'; '&#39;', ''''; '&amp;', '&'}'
    s = strrep(s, e{1}, e{2});
end
s = strrep(s, char(160), ' ');
end
