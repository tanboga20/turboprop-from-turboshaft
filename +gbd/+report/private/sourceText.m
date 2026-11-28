function s = sourceText(s, lang)
%SOURCETEXT A source of a trace entry as shown in lang.
%   s = sourceText(s, lang): English translates the design labels (whole texts, label_*)
%   and the prefixes of gbd.arch.m1.run (at the start or after '; ', prefix_*) through
%   the dictionary rows; the rest of each citation stays as written. Turkish shows it
%   as written. Used by gbd.report.entryHtml.

s = char(s);
if ~strcmp(lang, 'en')
    return
end
tr = texts('tr');
en = texts('en');
ids = fieldnames(tr);
for id = reshape(ids(startsWith(ids, 'label_')), 1, [])
    if strcmp(s, tr.(id{1}))
        s = en.(id{1});
        return
    end
end
for id = reshape(ids(startsWith(ids, 'prefix_')), 1, [])
    s = regexprep(s, ['(^|;\s*)' regexptranslate('escape', tr.(id{1}))], ['$1' en.(id{1})]);
end
end
