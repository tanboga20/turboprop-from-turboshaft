function s = sourceText(s, lang)
%SOURCETEXT A source of a trace entry or of a parameter value as shown in lang.
%   s = sourceText(s, lang): English translates through the dictionary rows the design
%   labels and the words of the parameter sources as whole texts (label_*; src_user,
%   src_default, src_script), the prefixes of gbd.arch.m1.run and of a library value at
%   the start or after '; ' (prefix_*, src_library) and the words of a parameter not
%   given (src_not_given); the rest of each citation stays as written. Turkish shows it
%   as written. Used by gbd.report.entryHtml and gbd.report.writeHtml.

s = char(s);
if ~strcmp(lang, 'en')
    return
end
tr = texts('tr');
en = texts('en');
ids = fieldnames(tr);
for id = [reshape(ids(startsWith(ids, 'label_')), 1, []), {'src_user', 'src_default', 'src_script'}]
    if strcmp(s, tr.(id{1}))
        s = en.(id{1});
        return
    end
end
for id = [reshape(ids(startsWith(ids, 'prefix_')), 1, []), {'src_library'}]
    s = regexprep(s, ['(^|;\s*)' regexptranslate('escape', tr.(id{1}))], ['$1' en.(id{1})]);
end
s = strrep(s, tr.src_not_given, en.src_not_given);
end
