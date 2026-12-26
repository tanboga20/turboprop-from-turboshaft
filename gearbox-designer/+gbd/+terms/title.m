function c = title(t, lang)
%TITLE The words of glossary entries as the headings of their explanations, in HTML.
%   c = gbd.terms.title(t, lang) is a cell with the word of each element of t (elements of
%   gbd.terms.list) in lang: a symbol typeset (K<sub>γ</sub>), any other word escaped.

c = gbd.terms.htmlOf({t.(lang)});
for k = find(strcmp({t.kind}, 'symbol'))
    c{k} = gbd.ui.sym(t(k).(lang), 'html');
end
end
