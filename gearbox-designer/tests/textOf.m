function s = textOf(html)
%TEXTOF The text of an HTML part, as a reader sees it.
%   s = textOf(html): the data URIs out first (their base64 may spell anything), then
%   the tags, then the five character references of gbd.ui.esc back.
%
%   Shared helper of the tests (not a test itself).

s = regexprep(html, 'src="data:[^"]*"', '');
s = regexprep(s, '<[^>]*>', '');
s = strrep(s, '&lt;', '<');
s = strrep(s, '&gt;', '>');
s = strrep(s, '&quot;', '"');
s = strrep(s, '&#39;', '''');
s = strrep(s, '&amp;', '&');
end
