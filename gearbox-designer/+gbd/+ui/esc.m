function s = esc(s)
%ESC Text made safe for HTML: & < > " and ' as character references.
%   s = gbd.ui.esc(s) for every text put into an HTML page: the uihtml parts of the app
%   (gbd.ui.cardHtml, the title bar, the trace view) and the HTML report.
s = char(s);
s = strrep(s, '&', '&amp;');
s = strrep(s, '<', '&lt;');
s = strrep(s, '>', '&gt;');
s = strrep(s, '"', '&quot;');
s = strrep(s, '''', '&#39;');
end
