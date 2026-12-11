function s = sourceText(s, lang, steps)
%SOURCETEXT A source, note or reference of the trace as a reader sees it in lang.
%   s = gbd.report.sourceText(s, lang)
%   s = gbd.report.sourceText(s, lang, steps)
%
%   The one place of the rule that a citation of the trace names no parameter id and no
%   code name of this app. s is a source of an input row or of a parameter value, or a
%   note or reference of an entry, as the code writes it: Turkish words with ids in it.
%   gbd.report.entryHtml shows its sources, notes and references through it, and
%   gbd.report.writeHtml and gbd.report.writeWorkbook their sources.
%
%   First, English translates the Turkish words through the dictionary
%   data/strings.csv, in this order:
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
%   Then, in both languages, the ids and code names are named for a reader:
%     - a value of the earlier project's inputs, "varsayım: rgb_inputs.<field>", cites
%       its file: "önceki çalışmanın varsayımı: rgb_inputs.m" (prefix_earlier); after
%       any other ': ' too ("3–5: rgb_inputs.m");
%     - a rule of the app's parameters, "gbd.params.definitions, <id>", is the label of
%       that input; the architecture catalogue, gbd.arch.catalog, reads "uygulamanın
%       mimari kataloğu" (src_app_catalog);
%     - any other code name of the app (gbd.arch.m3.run, gbd.phys.isa) is left out: an
%       assumption "varsayım: <code> (<note>)" or "uygulamanın varsayımı: <code>
%       (<note>)" reads "uygulamanın varsayımı: <note>"; a source "<code> (<note>)"
%       reads "uygulamanın hesabı: <note>" (src_app_calc); a code name in parentheses
%       is dropped; one in a sentence reads "uygulamanın hesabı";
%     - each parameter id (gbd.params.definitions) is its label, a choice after "id = "
%       the name of that choice (gbd.ui.readableText); i_min, the symbol of its own
%       parameter, stays a symbol;
%     - a step of the trace after "iz: " ("iz: stage1, stage2"), and the id of a step
%       with a dot anywhere (layout.offset, arch.select), is its number in steps, the
%       ids of the trace in order: "iz: 3. adım" (src_step); a step the trace does not
%       hold, or any step when steps is not given, reads "başka bir adım"
%       (src_step_other).
%   A file of the earlier project (rgb_layout.m:48, tooth_sets) stays as written: a
%   citation, which the page sets in code font (gbd.ui.prose). Symbols stay in their
%   source form; the page typesets them (gbd.ui.prose).

if nargin < 3
    steps = {};
end
s = char(s);
if strcmp(lang, 'en')
    s = english(s);
end
T = texts(lang);
s = libraryName(s, T, lang);
% the earlier project's inputs: its file
s = regexprep(s, '(?<=: )rgb_inputs\.[\w.]+( = f\.\w+)?(, [a-z]\w*_\w+)*', 'rgb_inputs.m');
s = regexprep(s, ['(^|;\s*)' regexptranslate('escape', T.prefix_assumption) ' rgb_inputs\.m'], ...
    ['$1' regexptranslate('escape', T.prefix_earlier) ' rgb_inputs.m']);
% the app's own code
s = strrep(s, 'gbd.params.definitions, ', '');
s = regexprep(s, 'gbd\.arch\.catalog(?![\w.])', regexptranslate('escape', T.src_app_catalog));
app = regexptranslate('escape', T.prefix_app);
for prefix = {T.prefix_assumption, T.prefix_app}
    s = regexprep(s, ['(^|;\s*)' regexptranslate('escape', prefix{1}) ' gbd\.[\w.]*\w( \(([^()]*)\))?'], ...
        ['$1' app ' $3']);
end
s = regexprep(s, '(^|;\s*)gbd\.[\w.]*\w \(([^()]*)\)', ...
    ['$1' regexptranslate('escape', T.src_app_calc) ': $2']);
s = regexprep(s, ' ?\(gbd\.[\w.]*\w\)', '');
s = regexprep(s, 'gbd\.[\w.]*\w', regexptranslate('escape', T.src_app_calc));
s = regexprep(s, ' +$', '');
% the parameter ids: their labels (i_min a symbol)
keep = char(1);
s = regexprep(s, '(?<![\w.])i_min(?!\w)', keep);
s = gbd.ui.readableText(s, lang);
s = strrep(s, keep, 'i_min');
% the steps of the trace: their numbers
s = stepText(s, T, steps);
end

function s = libraryName(s, T, lang)
% A library or example value, "kütüphane: <id> (…)" or "örnek: <id> (…)", with the name
% of its engine, propeller or example in lang instead of the id.
id = regexp(s, ['^(' regexptranslate('escape', T.src_library) '|' ...
    regexptranslate('escape', T.src_example) ') (\S+) \('], 'tokens', 'once');
if isempty(id)
    return
end
name = '';
if strcmp(id{1}, T.src_example)
    E = gbd.lib.examples();
    name = E.value(E.example == id{2} & E.param == "name_" + lang);
else
    for lib = {gbd.lib.engines(), gbd.lib.propellers()}
        k = find(lib{1}.id == id{2}, 1);
        if ~isempty(k)
            name = lib{1}.(['name_' lang])(k);
            break
        end
    end
end
if ~isempty(name)
    s = [id{1} ' ' char(name(1)) s(numel(id{1}) + numel(id{2}) + 2:end)];
end
end

function s = stepText(s, T, steps)
% Each step after the trace prefix, and each step id with a dot, as its number.
trace = regexptranslate('escape', T.prefix_trace);
[at, to] = regexp(s, [trace ' [a-z][\w.]*(, [a-z][\w.]*)*'], 'start', 'end');
head = numel(T.prefix_trace) + 1;
for m = numel(at):-1:1
    ids = strsplit(s(at(m) + head:to(m)), ', ');
    s = [s(1:at(m) + head - 1) strjoin(cellfun(@(id) step(id, T, steps), ids, ...
        'UniformOutput', false), ', ') s(to(m) + 1:end)];
end
dotted = ['(?<![\w.])(arch\.(screen|select)|derived\.(flat|ratio|tip|torque)|' ...
    'layout\.(offset|bearings|critical|shafts)|teeth\.rules)(?![\w.])'];
[at, to] = regexp(s, dotted, 'start', 'end');
for m = numel(at):-1:1
    s = [s(1:at(m) - 1) step(s(at(m):to(m)), T, steps) s(to(m) + 1:end)];
end
end

function t = step(id, T, steps)
% The number of step id in steps, or the words of a step the trace does not hold.
k = find(strcmp(steps, id), 1);
if isempty(k)
    t = T.src_step_other;
else
    t = sprintf(T.src_step, k);
end
end

function s = english(s)
% The Turkish words of a source in English (the first part of the help).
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
