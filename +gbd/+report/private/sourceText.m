function s = sourceText(s, lang)
%SOURCETEXT A source of a trace entry or of a parameter value as shown in lang.
%   s = sourceText(s, lang): Turkish shows it as written. English translates its Turkish
%   words through the dictionary data/strings.csv, in this order:
%     - a whole text that is a design label or a word of the parameter sources
%       (label_*; src_user, src_default, src_script, src_recommended);
%     - a library value, "kütüphane: <id> (<source>)" (gbd.lib.applyEngine,
%       gbd.lib.applyPropeller), as "library: <id> (<source_en>)" with the English source
%       of its row; the id is looked up in the engines (gbd.lib.engines) first, then in
%       the propellers (gbd.lib.propellers);
%     - an example value, "örnek: <id> (<source>)" (gbd.lib.applyExample), as "example:
%       <id> (<source_en>)" with the English source of the row of the example id
%       (gbd.lib.examples) whose source it is;
%     - the notes of the trace sources (srcnote_*: gbd.arch.sharedEntries,
%       gbd.arch.screen, gbd.arch.m1.run): the whole text or a part of it between '; '
%       that is the Turkish of a note, and every group in parentheses that is;
%     - the prefixes of the trace sources and of a library or example value at the start
%       or after '; ' (prefix_*, src_library, src_example) and the words of a parameter
%       not given (src_not_given).
%   The rest of each citation (names, files, ids) stays as written. Used by
%   gbd.report.entryHtml and gbd.report.writeHtml.

s = char(s);
if ~strcmp(lang, 'en')
    return
end
tr = texts('tr');
en = texts('en');
ids = fieldnames(tr);
words = {'src_user', 'src_default', 'src_script', 'src_recommended'};
for id = [reshape(ids(startsWith(ids, 'label_')), 1, []), words]
    if strcmp(s, tr.(id{1}))
        s = en.(id{1});
        return
    end
end
lib = libraryText(s, tr.src_library, en.src_library);
if ~isempty(lib)
    s = lib;
    return
end
lib = exampleText(s, tr.src_example, en.src_example);
if ~isempty(lib)
    s = lib;
    return
end
for id = reshape(ids(startsWith(ids, 'srcnote_')), 1, [])
    s = regexprep(s, ['(^|;\s*)' regexptranslate('escape', tr.(id{1})) '(?=\s*;|$)'], ...
        ['$1' en.(id{1})]);
    s = strrep(s, ['(' tr.(id{1}) ')'], ['(' en.(id{1}) ')']);
end
for id = [reshape(ids(startsWith(ids, 'prefix_')), 1, []), {'src_library', 'src_example'}]
    s = regexprep(s, ['(^|;\s*)' regexptranslate('escape', tr.(id{1}))], ['$1' en.(id{1})]);
end
s = strrep(s, tr.src_not_given, en.src_not_given);
end

function out = libraryText(s, prefix_tr, prefix_en)
% The English of a library value "<prefix_tr> <id> (<source>)": "<prefix_en> <id>
% (<source_en>)" from the row of id, looked up in the engines first, then in the
% propellers; '' for any other text, an id of neither or a source that is not its row's.
out = '';
id = regexp(s, ['^' regexptranslate('escape', prefix_tr) ' (\S+) \('], 'tokens', 'once');
if isempty(id)
    return
end
T = gbd.lib.engines();
k = find(T.id == id{1}, 1);
if isempty(k)
    T = gbd.lib.propellers();
    k = find(T.id == id{1}, 1);
end
if ~isempty(k) && strcmp(s, sprintf('%s %s (%s)', prefix_tr, T.id(k), T.source(k))) ...
        && strlength(T.source_en(k)) > 0
    out = sprintf('%s %s (%s)', prefix_en, T.id(k), T.source_en(k));
end
end

function out = exampleText(s, prefix_tr, prefix_en)
% The English of an example value "<prefix_tr> <id> (<source>)": "<prefix_en> <id>
% (<source_en>)" from the row of the example id with that source; '' for any other text,
% an id without rows or a source that is none of its rows'.
out = '';
id = regexp(s, ['^' regexptranslate('escape', prefix_tr) ' (\S+) \('], 'tokens', 'once');
if isempty(id)
    return
end
T = gbd.lib.examples();
T = T(T.example == id{1}, :);
k = find(arrayfun(@(j) strcmp(s, sprintf('%s %s (%s)', prefix_tr, T.example(j), T.source(j))), ...
    1:height(T)), 1);
if ~isempty(k) && strlength(T.source_en(k)) > 0
    out = sprintf('%s %s (%s)', prefix_en, T.example(k), T.source_en(k));
end
end
