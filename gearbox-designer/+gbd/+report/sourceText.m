function s = sourceText(s, lang, steps, others)
%SOURCETEXT A source, note or reference of the trace as a reader sees it in lang.
%   s = gbd.report.sourceText(s, lang)
%   s = gbd.report.sourceText(s, lang, steps)
%   s = gbd.report.sourceText(s, lang, steps, others)
%
%   The one place of the rule that a citation of the trace names no parameter id and no
%   code name of this app. s is a source of an input row or of a parameter value, or a
%   note or reference of an entry, as the code writes it: Turkish words with ids in it.
%   gbd.report.entryHtml shows its sources, notes and references through it, and
%   gbd.report.writeHtml and gbd.report.writeWorkbook their sources.
%
%   First, English translates the Turkish words through the dictionary
%   data/strings, in this order:
%     - a whole text that is a design label or a word of the parameter sources
%       (label_*; src_user, src_default, src_script, src_recommended, src_earlier,
%       src_l10_usual, src_agb);
%     - a library value, "kütüphane: <id> (<source>)" (gbd.lib.applyEngine,
%       gbd.lib.applyPropeller), as "library: <id> (<source_en>)" with the English source
%       of its row; the id is looked up in the engines (gbd.lib.engines) first, then in
%       the propellers (gbd.lib.propellers), then among the engine's own data
%       (gbd.lib.engineData);
%     - an example value, "örnek: <id> (<source>)" (gbd.lib.applyExample), as "example:
%       <id> (<source_en>)" with the English source of the row of the example id
%       (gbd.lib.examples) whose source it is;
%     - the notes of the trace sources (srcnote_*: gbd.arch.sharedEntries,
%       gbd.arch.screen, gbd.arch.m1.run): the whole text or a part of it between '; '
%       that is the Turkish of a note, also behind "uygulamanın varsayımı:", and every
%       group in parentheses that is;
%     - the prefixes of the trace sources and of a library or example value at the start
%       or after '; ' (prefix_*, src_library, src_example) and the words of a parameter
%       not given (src_not_given).
%   Then, in both languages, the ids and code names are named for a reader:
%     - a decision about a value that is not given (gbd.params.decision) is its sentence
%       (src_without, src_estimated);
%     - a general choice of the app, "genel: <field>" (gbd.arch.entries.ownEntries), is
%       what the choice is and why (gbd.lib.generalChoice);
%     - the id of a library engine or propeller or of an example, after "kütüphane: " or
%       "örnek: " and anywhere else it stands as a word, is its name (idNames);
%     - what the code takes from the sizing calculations (the folder sizing) names no
%       file of them and no line, which a reader cannot open (sizingWords): a value of
%       their inputs, "varsayım: rgb_inputs.<field>", is "uygulamanın varsayımı"
%       (prefix_app), with the note or the standard after it, "uygulamanın varsayımı
%       (ISO 54)"; a value one of its
%       functions works out, "rgb_mass('pinion') (rgb_layout.m:47)", is "hesaptan: bu adım"
%       (src_step_this); a reference leaves the code files out and keeps the
%       books and the standards;
%     - a rule of the app's parameters, "gbd.params.definitions, <id>", is the label of
%       that input; the architecture catalogue, gbd.arch.catalog, reads "uygulamanın
%       mimari kataloğu" (src_app_catalog);
%     - any other code name of the app (gbd.arch.m3.run, gbd.phys.isa) is left out: an
%       assumption "varsayım: <code> (<note>)" or "uygulamanın varsayımı: <code>
%       (<note>)" reads "uygulamanın varsayımı: <note>", without a note "uygulamanın
%       varsayımı"; a source "<code> (<note>)"
%       reads "uygulamanın hesabı: <note>" (src_app_calc); a code name in parentheses
%       is dropped; one in a sentence reads "uygulamanın hesabı";
%     - each parameter id (gbd.params.definitions) is its label, a choice after "id = "
%       the name of that choice (gbd.ui.readableText); i_min, the symbol of its own
%       parameter, stays a symbol;
%     - the word before it, "parametre:", reads "girdi:" (src_word_parameter);
%     - a step of the trace after "iz: " ("iz: stage1, stage2") is its number in steps,
%       the ids of the trace in order: "hesaptan: 3. adım" (src_word_trace, src_step); a step the trace does
%       not hold, or any step when steps is not given, reads "başka bir adım"
%       (src_step_other). Any other id of steps is its number too: one with a dot, a
%       digit or an underscore wherever it stands as a word ("in stage1 and stage2",
%       layout.offset), one of letters only (select, mass) alone in parentheses or
%       before the title of its step in parentheses ("mass (Kütle dökümü)"). others
%       are the ids of the run's other trace (the shared steps, for the trace of a
%       candidate): such a step reads "başka bir adım" (src_step_other), as does a
%       dotted step of another architecture's trace that neither names
%       (teeth.rules in a guide shared by the architectures).
%   A file of the folder sizing within a sentence of a note or a guide (rgb_layout.m:48)
%   stays as written: gbd.report.citationWords names it in words. A script of it named
%   there without its file, with a field or as a call (tooth_sets, rgb_inputs.rim,
%   rgb_mass('gear2')), is its file (tooth_sets.m, rgb_inputs.m, rgb_mass.m:
%   sizingFiles). Symbols stay in their source form; the page typesets them
%   (gbd.ui.prose).

if nargin < 3
    steps = {};
end
if nargin < 4
    others = {};
end
s = char(s);
decided = gbd.params.decision(s);
if ~isempty(decided) && ~any(strcmp(s, {'without', 'estimated'}))
    s = gbd.ui.str(['src_' decided], lang);
    return
end
if strcmp(lang, 'en')
    s = english(s);
end
T = texts(lang);
s = generalChoices(s, lang);
s = libraryName(s, T, lang);
s = idNames(s, lang);
% the inputs of the sizing calculations, and any other name of their code (a function, a
% field of the inputs, a call): its file, then the words for it
s = regexprep(s, '(?<=: )rgb_inputs\.[\w.]+( = f\.\w+)?(, [a-z]\w*_\w+)*', 'rgb_inputs.m');
s = sizingWords(sizingFiles(s), T);
% the app's own code
s = strrep(s, 'gbd.params.definitions, ', '');
s = regexprep(s, 'gbd\.arch\.catalog(?![\w.])', regexptranslate('escape', T.src_app_catalog));
app = regexptranslate('escape', T.prefix_app);
for prefix = {T.prefix_assumption, T.prefix_app}
    code = ['(^|;\s*)' regexptranslate('escape', prefix{1}) ' gbd\.[\w.]*\w'];
    s = regexprep(s, [code ' \(([^()]*)\)'], ['$1' app ' $2']);
    s = regexprep(s, code, ['$1' app]);
end
s = regexprep(s, '(^|;\s*)gbd\.[\w.]*\w \(([^()]*)\)', ...
    ['$1' regexptranslate('escape', T.src_app_calc) ': $2']);
s = regexprep(s, ' ?\(gbd\.[\w.]*\w\)', '');
s = regexprep(s, 'gbd\.[\w.]*\w', regexptranslate('escape', T.src_app_calc));
s = regexprep(s, ' +$', '');
% an assumption of the app without a note: its words alone, no dangling colon
s = regexprep(s, ['(^|;\s*)' app '\s*(?=;|$)'], ['$1' regexptranslate('escape', regexprep(T.prefix_app, ':$', ''))]);
% the parameter ids: their labels (i_min a symbol)
keep = char(1);
s = regexprep(s, '(?<![\w.])i_min(?!\w)', keep);
s = gbd.ui.readableText(s, lang);
s = strrep(s, keep, 'i_min');
% the steps of the trace: their numbers
s = stepText(s, T, steps, others);
% the two words the code writes before an input and a step, as a reader sees them
s = regexprep(s, ['(?<!\w)' regexptranslate('escape', T.prefix_parameter)], regexptranslate('escape', T.src_word_parameter));
s = regexprep(s, ['(?<!\w)' regexptranslate('escape', T.prefix_trace) ' '], [regexptranslate('escape', T.src_word_trace) ' ']);
end

function s = generalChoices(s, lang)
% Each general choice of the app, "genel: <field>", as its text in lang.
[id, at, to] = regexp(s, '(?<!\w)genel: ((?:f\.)?\w+)', 'tokens', 'start', 'end');
for k = numel(id):-1:1
    c = gbd.lib.generalChoice(id{k}{1});
    if ~isempty(c)
        s = [s(1:at(k) - 1) c.(['text_' lang]) s(to(k) + 1:end)];
    end
end
end

function s = sizingFiles(s)
% Each function of the folder sizing named without its file, alone, with a field of it or as
% a call (tooth_sets, rgb_inputs.rim, rgb_mass('gear2')), as its file: tooth_sets.m,
% rgb_inputs.m, rgb_mass.m. A file citation (rgb_layout.m:48) stays as it is.
s = regexprep(s, ['(?<![\w./-])(' scripts() ')(?!\.m(?!\w))(\.[A-Za-z]\w*)*' ...
    '(\([^()]*\))?(?!\w)'], '$1.m');
end

function p = scripts()
% The names of the sizing functions, as alternatives of a pattern.
p = ['bearing_req|critical_speed|gear_geometry|iso6336_lite|planet_bearing|planet_stage|' ...
    'rgb_inputs|rgb_layout|rgb_mass|rgb_search|run_rgb_sizing|shaft_check|size_shaft|' ...
    'size_stage1|size_stage2|test_rgb_sizing|tooth_sets|tooth_set_check'];
end

function s = sizingWords(s, T)
% The files of the folder sizing (as sizingFiles leaves them) in a source or a reference
% as words: a reader does not have the files.
if ~contains(s, '.m')
    return
end
app = regexptranslate('escape', regexprep(T.prefix_app, ':$', ''));
% an input of it: an assumption of the app; its note or its standard stays
s = regexprep(s, ['(^|;\s*)(?:' regexptranslate('escape', T.prefix_assumption) '|' app ...
    ':) rgb_inputs\.m'], ['$1' app]);
s = regexprep(s, ' \(rgb_search\.m\)(?=:)', '');         % "arama (rgb_search): geçerli tasarımlar"
s = regexprep(s, ',? (?:ve|and) sizing/\w+\.m(?!\w)', '');
% part by part between '; ' outside parentheses
depth = cumsum((s == '(') - (s == ')'));
at = strfind(s, '; ');
at = [-1, at(depth(at) == 0), numel(s) + 1];
parts = arrayfun(@(k) s(at(k) + 2:at(k + 1) - 1), 1:numel(at) - 1, 'UniformOutput', false);
% a value one of its functions works out: a result of this step
file = ['(?:' scripts() ')\.m(?::[\d, –-]*\d)?'];
parts = regexprep(parts, ['^' file '(?: \(' file '\))?(?=$| \()'], ...
    regexptranslate('escape', [T.src_word_trace ' ' T.src_step_this]));
% a reference to a code file of it alone: left out where another one stays
code = ~cellfun(@isempty, regexp(parts, '^(?:GearboxDesigner )?sizing/\w+\.m(?!\w)', 'once'));
if any(code) && ~all(code)
    parts = parts(~code);
end
s = strjoin(parts, '; ');
end

function s = idNames(s, lang)
% Any other id of a library engine or propeller or of an example in s, wherever it
% stands as a word, as its name in lang (an id with an underscore or a digit: no word of
% a sentence is one).
persistent ids names
if isempty(ids)
    E = gbd.lib.engines();
    P = gbd.lib.propellers();
    X = gbd.lib.examples();
    x = cellstr(unique(X.example(X.param == "name_tr"), 'stable'));
    nameOf = @(id, l) char(X.value(X.example == id & X.param == "name_" + l));
    ids = [cellstr(E.id); cellstr(P.id); x];
    names.tr = [cellstr(E.name_tr); cellstr(P.name_tr); cellfun(@(id) nameOf(id, 'tr'), x, 'UniformOutput', false)];
    names.en = [cellstr(E.name_en); cellstr(P.name_en); cellfun(@(id) nameOf(id, 'en'), x, 'UniformOutput', false)];
    keep = ~cellfun(@isempty, regexp(ids, '[_\d]', 'once'));
    ids = ids(keep);
    names.tr = names.tr(keep);
    names.en = names.en(keep);
end
for k = 1:numel(ids)
    if contains(s, ids{k})
        s = regexprep(s, ['(?<![\w.])' regexptranslate('escape', ids{k}) '(?![\w.])'], ...
            regexptranslate('escape', names.(lang){k}));
    end
end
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

function s = stepText(s, T, steps, others)
% Each step after the trace prefix, and each step of the trace (steps, its own ids) that
% a text names by its id, as its number. An id with a dot, a digit or an underscore
% (layout.offset, stage1) is a step anywhere it stands as a word; an id of letters only
% (select, mass), which is also a word of the language, only where a text names a step
% by it: alone in parentheses, "(select)", or before the title of the step in
% parentheses, "mass (Kütle dökümü)".
trace = regexptranslate('escape', T.prefix_trace);
[at, to] = regexp(s, [trace ' [a-z][\w.]*(, [a-z][\w.]*)*'], 'start', 'end');
head = numel(T.prefix_trace) + 1;
for m = numel(at):-1:1
    ids = strsplit(s(at(m) + head:to(m)), ', ');
    s = [s(1:at(m) + head - 1) strjoin(cellfun(@(id) step(id, T, steps), ids, ...
        'UniformOutput', false), ', ') s(to(m) + 1:end)];
end
for id = reshape(unique([reshape(steps, 1, []), reshape(others, 1, [])]), 1, [])
    name = regexptranslate('escape', id{1});
    if isempty(regexp(id{1}, '[._\d]', 'once'))
        pattern = ['(?<=\()' name '(?=\))|(?<![\w.])' name '(?= \([A-ZÇĞİÖŞÜ])'];
    else
        pattern = ['(?<![\w.])' name '(?![\w.])'];
    end
    [at, to] = regexp(s, pattern, 'start', 'end');
    for m = numel(at):-1:1
        s = [s(1:at(m) - 1) step(id{1}, T, steps) s(to(m) + 1:end)];
    end
end
% a step of another architecture's trace (teeth.rules, layout.shafts in a shared guide):
% another step
s = regexprep(s, '(?<![\w.])(arch|derived|layout|teeth|select|stage\d|mass)\.[a-z]\w*(?![\w.])', ...
    regexptranslate('escape', T.src_step_other));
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
persistent labels notes prefixes
tr = texts('tr');
en = texts('en');
if isempty(labels)
    ids = fieldnames(tr);
    labels = [reshape(ids(startsWith(ids, 'label_')), 1, []), ...
        {'src_user', 'src_default', 'src_script', 'src_recommended', 'src_earlier', 'src_l10_usual', 'src_agb'}];
    notes = reshape(ids(startsWith(ids, 'srcnote_')), 1, []);
    prefixes = [reshape(ids(startsWith(ids, 'prefix_')), 1, []), {'src_library', 'src_example'}];
end
for id = labels
    if strcmp(s, tr.(id{1}))
        s = en.(id{1});
        return
    end
end
if startsWith(s, tr.src_agb)                 % what else the accessory gearbox said with its distance
    b = gbd.agb.readFromBox(s);
    s = en.src_agb;
    if any(b.push > 0)
        s = [s, sprintf(en.src_agb_push, b.push)];
    end
    if isfinite(b.before{1})
        s = [s, sprintf(en.src_agb_before, b.before{1}, english(b.before{2}))];
    end
    return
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
for id = notes
    if ~contains(s, tr.(id{1}))
        continue
    end
    s = regexprep(s, ['(^|;\s*|(?:^|;\s*)' regexptranslate('escape', tr.prefix_app) '\s*)' ...
        regexptranslate('escape', tr.(id{1})) '(?=\s*;|$)'], ['$1' en.(id{1})]);
    s = strrep(s, ['(' tr.(id{1}) ')'], ['(' en.(id{1}) ')']);
end
for id = prefixes
    if ~contains(s, tr.(id{1}))
        continue
    end
    s = regexprep(s, ['(^|;\s*)' regexptranslate('escape', tr.(id{1}))], ['$1' en.(id{1})]);
end
s = strrep(s, tr.src_not_given, en.src_not_given);
end

function out = libraryText(s, prefix_tr, prefix_en)
% The English of a library value "<prefix_tr> <id> (<source>)": "<prefix_en> <id>
% (<source_en>)" from the row of id, looked up in the engines first, then in the
% propellers and in the engine's own data; '' for any other text, an id of neither or a source that is not its row's.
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
    return
end
D = gbd.lib.engineData(id{1});
k = find(strcmp(s, arrayfun(@(d) sprintf('%s %s (%s)', prefix_tr, id{1}, d.source), D, ...
    'UniformOutput', false)), 1);
if ~isempty(k)
    out = sprintf('%s %s (%s)', prefix_en, id{1}, D(k).source_en);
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
