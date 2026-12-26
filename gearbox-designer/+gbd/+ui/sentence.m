function s = sentence(s, lang)
%SENTENCE A text as a sentence of its own: a capital at its start, a full stop at its end.
%   s = gbd.ui.sentence(text, lang) leaves an end the text already has (. ? ! : …), so a
%   text that is a sentence itself gets no second full stop. '' stays ''.

s = strtrim(char(s));
if ~isempty(s)
    s = gbd.ui.upperFirst(s, lang);
    if ~any(s(end) == '.?!:…')
        s = [s '.'];
    end
end
end
