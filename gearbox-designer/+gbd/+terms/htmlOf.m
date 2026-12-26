function c = htmlOf(c)
%HTMLOF Texts of the glossary as HTML, a whole list at once.
%   h = gbd.terms.htmlOf(c) is gbd.ui.prose(c{k}, 'html') of each text of the cell c: escaped,
%   its symbols typeset. Most texts hold no symbol and nothing to escape and are given back as
%   they are, which keeps a glossary of a thousand entries quick.

special = ~cellfun(@isempty, regexp(c, '[_^{}\\&<>"'']|[A-Za-zα-ωΑ-Ω],\d|\.(?:m|pdf|csv|json|txt|mat|png|py)\>', 'once'));
for k = reshape(find(special), 1, [])
    c{k} = gbd.ui.prose(c{k}, 'html');
end
end
