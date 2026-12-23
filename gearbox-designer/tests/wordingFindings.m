function [found, count, texts] = wordingFindings(file, only)
%WORDINGFINDINGS What the wording rules find in the texts of one file.
%   [found, count] = wordingFindings(file) checks every text a reader sees in file, a path
%   from the root of the repository, and lists what breaks a rule, one line each: the
%   rule, the language, the text (its id, or its line in a code file) and the part at
%   fault. count is the number of texts read. file is
%     - a dictionary (id;tr;en) or another table with column pairs <name>_tr, <name>_en,
%     - a code file with texts in both languages: the char literals of a bracket are one
%       text, a part filled in between them reads %s; a file without a Turkish text holds
%       messages for programmers and is not checked.
%   The rules are those a machine can check; the numbers are the ones the findings start
%   with. Their patterns stand in tests/fixtures/wording_rules.csv, the words and the
%   explanations in data/terms.csv:
%     D1   a sentence has at most 20 words (English 24), a text of three sentences or more
%          12 on average (English 15). A document, a unit or a symbol in parentheses, the
%          source line and a list of factors (parts between ' · ') do not count
%     D2   no semicolon (but in a list of numbers or documents), one colon a sentence, no
%          parenthesis inside a parenthesis
%     D3   a Turkish sentence of more than six words ends in a finite verb; the explanation
%          of a term (data/terms.csv) may be a noun
%     D4   no form of "siz" and no short form (don't); nobody is addressed in the reports,
%          the methods, the scope and the texts of the code (the calculation steps)
%     D5   a text does not start with a symbol and has at most two symbols a sentence
%     D6   a calculator's file that uses a term with an explanation holds the explanation.
%          Only a row of kind term: the app explains the other kinds (a technical word, an
%          abbreviation, a symbol, the number of a standard) where they are clicked. A word of two meanings has a row for
%          each: one with pages in its column where counts there, the other elsewhere
%     D7   no old name of a term. A phrase in which the same word means another thing (a
%          tool that is a wrench, not a page) stands in a row D7not of the patterns, its
%          column text naming the places, <file>:<id>, where it holds (empty: everywhere)
%     D8   no inner name: a function, a file, a step of the earlier project
%     D9   the place in a document (table, page) stands in parentheses or after "Kaynak:"
%     D10  a remedy (<...>_action) says what to do, or that there is nothing to do
%     D12  no Turkish case ending after a filled-in part
%     D13  both languages have the same filled-in parts and the same numbers
%     D15  the name of an input has at most 30 letters, and no two start alike
%   The reference of a calculation step, a code text that cites documents and does not end
%   as a sentence, is no sentence either: D1 leaves it out, and it may name the earlier
%   project and its requirement by their public names, where a reader finds them.
%   (D11, the rounding of a value beside its limit, is gbd.ui.fmtShort. D14 and D16, what a
%   rewritten text lost, need the old text.) A label, heading or button is no sentence: D1,
%   D3, D5 and D9 leave it out. The rows label and source of the patterns name the ids of
%   further labels and sources: the columns of a table, whose texts have the id <key> <column>.
%
%   [~, count, texts] = wordingFindings(file, 'texts') checks nothing and gives the texts: a
%   struct with the cells ids, tr and en, the other language of a code file ''.
%
%   Shared helper of the tests (not a test itself).

root = fileparts(fileparts(mfilename('fullpath')));
[ids, tr, en, code] = textsOf(fullfile(root, file));
count = numel(ids);
found = {};
texts = struct('ids', {ids}, 'tr', {tr}, 'en', {en});
if nargin > 1 && strcmp(only, 'texts')
    return
end
for k = 1:count
    place = [file ':' ids{k}];
    found = [found, checkText(ids{k}, tr{k}, 'tr', code, place), checkText(ids{k}, en{k}, 'en', code, place)]; %#ok<AGROW>
    if ~code
        found = [found, checkPair(ids{k}, tr{k}, en{k})]; %#ok<AGROW>
    end
end
if ~code
    found = [found, checkPage(ids, tr, 'tr'), checkPage(ids, en, 'en')];
end
end

% ---------------------------------------------------------------- one text

function out = checkText(id, s, lang, code, place)
out = {};
if isempty(strtrim(s)) || matches(id, kinds('skip'))
    return
end
P = patterns();
turkish = strcmp(lang, 'tr');
S = sentencesOf(s);
single = isscalar(S) && isempty(regexp(strtrim(s), '[.?!:]("|”|\))?$', 'once'));
label = matches(id, kinds('label')) || (single && wordCount(s) <= 8);
source = matches(id, kinds('source')) || (code && matches(s, [P.cite '|Handbook|Temiz|TDS|' P.project]) ...
    && ~matches(strtrim(s), '[.?!:]$'));
listed = contains(S, ' · ');
if ~label && ~(code && source)
    limit = [24 15];
    if turkish
        limit = [20 12];
    end
    n = cellfun(@wordCount, S(~listed));
    T = S(~listed);
    for j = find(n > limit(1))
        add('D1', sprintf('%d words (at most %d)', n(j), limit(1)), T{j});
    end
    if numel(n) >= 3 && mean(n) > limit(2)
        add('D1', sprintf('%.1f words a sentence (at most %d)', mean(n), limit(2)), '');
    end
end
if ~source
    t = regexprep(withoutSource(s), ['\([^()]*(' P.cite ')[^()]*\)'], ' ');
    t = regexprep(t, '\d; ?(?=[\d%−-])', ' ');
    if any(t == ';')
        add('D2', 'a semicolon', t(max(1, find(t == ';', 1) - 50):end));
    end
    for j = find(cellfun(@(x) numel(strfind(x, ': ')) > 1, S) & ~listed)
        add('D2', 'two colons in a sentence', S{j});
    end
    if ~contains(id, '_m_') && matches(regexprep(s, ['[' P.letters 'α-ω\d/]\([^()]*\)'], 'f'), '\([^()]*\(')
        add('D2', 'a parenthesis in a parenthesis', s);
    end
end
if turkish && ~label && ~source && ~contains(id, '_m_')
    for j = find(~listed & ~ismember(S, explained()))
        word = lastWords(S{j}, P);
        if ~isempty(word) && ~any(cellfun(@(w) any(cellfun(@(p) matches(w, p), P.D3.tr)), word))
            add('D3', ['no verb at the end ("' word{1} '")'], S{j});
        end
    end
end
l = lower_(s, lang);
use({'D4siz', 'D4short'}, l, 'D4');
if code || matches(id, kinds('impersonal'))
    use({'D4sen'}, l, 'D4');
end
if ~label && ~source && ~contains(id, '_m_')
    if matches(s, ['^\s*' P.symbol])
        add('D5', 'starts with a symbol', s);
    end
    for j = 1:numel(S)
        y = regexprep(S{j}, '\([^()]*\)', ' ');
        k = numel(unique(regexp(y, P.symbol, 'match')));
        if k > 2 && ~any(y == '=') && ~listed(j)
            add('D5', sprintf('%d symbols in a sentence', k), S{j});
        end
    end
end
if ~source
    l = lower_(undocumented(s, lang, place), lang);
    [at, old] = regexp(l, P.old.(lang), 'start', 'match');
    for j = 1:numel(at)
        k = find(cellfun(@(p) matches(l(max(1, at(j) - 1):min(end, at(j) + numel(old{j}))), p), ...
            P.oldEach.(lang)(:, 1)), 1);
        name = '';
        if ~isempty(k)
            name = P.oldEach.(lang){k, 2};
        end
        add('D7', sprintf('"%s" is now "%s"', old{j}, name), around(s, at(j), numel(old{j})));
    end
end
if code && source                           % the reference of a step names the project
    use({'D8'}, regexprep(s, [P.project '|LD-\d+'], ' '), 'D8');
elseif ~startsWith(id, 'srcnote_')
    use({'D8'}, s, 'D8');
end
if ~label && ~source
    use({'D9'}, regexprep(withoutSource(s), '\([^()]*\)', ' '), 'D9');
end
l = lower_(s, lang);
if matches(id, '_action\d*$') && ~label && ~any(cellfun(@(p) matches(l, p), P.D10.(lang)))
    add('D10', 'the remedy does not say what to do', s);
end
use({'D12'}, s, 'D12');

    function add(rule, what, where)
        out{end + 1} = strtrim(sprintf('%s %s %s: %s | %s', rule, lang, id, what, where(1:min(end, 110))));
    end

    function use(names, t, rule)
        for n = names
            for p = P.(n{1}).(lang)
                [a, m] = regexp(t, p{1}, 'start', 'match', 'once');
                if ~isempty(a)
                    add(rule, P.meaning.(n{1}), around(t, a, numel(m)));
                end
            end
        end
    end
end

function out = checkPair(id, tr, en)
% The filled-in parts and the numbers of both languages.
out = {};
if isempty(tr) || isempty(en) || matches(id, kinds('skip'))
    return
end
parts = @(s) regexp(regexprep(s, '%%', ''), '%[\d.$]*[a-zA-Z]', 'match');    % %%%s is a percent sign and a part
if ~isequal(parts(tr), parts(en))
    out{end + 1} = sprintf('D13 %s: the filled-in parts differ: %s and %s', id, strjoin(parts(tr)), strjoin(parts(en)));
end
if ~matches(id, kinds('source')) && ~isequal(numbersOf(tr, 'tr'), numbersOf(en, 'en'))
    out{end + 1} = sprintf('D13 %s: the numbers differ: %s and %s', id, mat2str(numbersOf(tr, 'tr')), ...
        mat2str(numbersOf(en, 'en')));
end
end

function out = checkPage(ids, s, lang)
% The names of the inputs of a calculator and the terms its page must explain.
out = {};
at = find(~cellfun(@isempty, regexp(ids, '^[a-z]+_in_', 'once')));
seen = containers.Map('KeyType', 'char', 'ValueType', 'char');
for k = at
    if numel(s{k}) > 30
        out{end + 1} = sprintf('D15 %s %s: %d letters (at most 30) | %s', lang, ids{k}, numel(s{k}), s{k}); %#ok<AGROW>
    end
    key = s{k}(1:min(end, 20));
    if isKey(seen, key) && numel(s{k}) > 20
        out{end + 1} = sprintf('D15 %s %s: starts like %s | %s', lang, ids{k}, seen(key), s{k}); %#ok<AGROW>
    elseif ~isKey(seen, key)
        seen(key) = ids{k};
    end
end
if ~any(~cellfun(@isempty, regexp(ids, '_howto_1$', 'once')))
    return
end
whole = lower_(strjoin(s(cellfun(@(id) ~matches(id, kinds('skip')), ids)), ' '), lang);
T = terms();
P = patterns();
page = extractBefore(ids{find(~cellfun(@isempty, regexp(ids, '_howto_1$', 'once')), 1)}, '_howto_1');
here = cellfun(@(w) any(endsWith(strsplit(w, '|'), ['.' page])), T.where);
taken = lower(T.(lang)(here));                  % words with a meaning of their own on this page
for k = reshape(find(ismember(T.kind, {'', 'term'}) & (here | (cellfun(@isempty, T.where) ...
        & ~ismember(lower(T.(lang)), taken)))), 1, [])
    e = T.(['explain_' lang]){k};
    if ~isempty(e) && matches(whole, ['(?<![' P.letters '])' regexptranslate('escape', lower_(T.(lang){k}, lang))]) ...
            && ~contains(whole, lower_(e, lang))
        out{end + 1} = sprintf('D6 %s: "%s" is not explained on the page | %s', lang, T.(lang){k}, e); %#ok<AGROW>
    end
end
end

% ---------------------------------------------------------------- the kinds of texts

function p = kinds(name)
% The ids of a kind of text.
switch name
    case 'skip'         % search words, formulas, drawing labels, code comments, words of keys
        p = ['_keywords$|_formula_\d+$|_fig_ylabel$|^script_|^prefix_|^src_|^earlier_|^html_kicker$'];
    case 'label'        % names, headings, buttons
        p = ['_in_|_col_|_sec_|^choice_|_title$|^page_state_|_headline|_fig_|^fig_|^label_|^group_|' ...
            '_c_|_check_|_btn_|_unit_|' strjoin(patterns().label.tr, '|')];
    case 'source'       % where a value comes from
        p = ['^srcnote_|_src_|_source|_ref|' strjoin(patterns().source.tr, '|')];
    case 'impersonal'   % texts of the reports, the methods, the scope
        p = ['^(?!(?:help|input|tool)_)(?:(?:html|sum|fig|val|srcnote|m3|fit|cause|mass)_|' ...
            '.*(?:_scope_|_sources_|_cov_|_m_|_formula|_reason|_summary))'];
end
end

function P = patterns()
% The patterns of the rules, compiled once: each rule a struct with a cell per language.
persistent C
if isempty(C)
    C.letters = 'A-Za-zçğıöşüÇĞİÖŞÜâîû';
    C.cite = 'ISO|DIN|NASA|SAE|VDI|AGMA|ICAO|Shigley|Dudley|Lynwander|Eastman|Tablo|Table|EN \d|ASME|CFR|TCDS|US \d';
    C.project = 'turboprop-from-turboshaft';    % the public name of the earlier project
    C.symbol = ['(?<![' C.letters '\d])([A-Za-zα-ωΑ-Ω]{1,3}_(\{[^}]*\}|[A-Za-zα-ω0-9]+(,[A-Za-z0-9]+)*)|' ...
        '[α-ωΑ-Ω][A-Za-z]*(?![' C.letters ']))'];
    file = fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'wording_rules.csv');
    R = gbd.lib.readLibrary(file, {});
    for k = 1:height(R)
        name = char(R.rule(k));
        if ~isfield(C, name)
            C.(name) = struct('tr', {{}}, 'en', {{}});
            C.meaning.(name) = char(R.meaning(k));
        end
        for lang = {'tr', 'en'}
            if ismissing(R.lang(k)) || R.lang(k) == "" || R.lang(k) == lang{1}
                C.(name).(lang{1}){end + 1} = bounded(char(R.pattern(k)), C.letters);
                C.places.(name).(lang{1}){numel(C.(name).(lang{1}))} = char(fillmissing(R.text(k), 'constant', ""));
            end
        end
    end
    T = terms();
    for lang = {'tr', 'en'}
        each = cell(0, 2);
        for k = 1:height(T)
            for old = strsplit(T.(['old_' lang{1}]){k}, '|')
                if isempty(old{1})
                    continue
                end
                word = regexptranslate('escape', lower_(strrep(old{1}, '!', ''), lang{1}));
                last = '';
                if endsWith(old{1}, '!')            % the whole word only
                    last = '{>}';
                end
                each(end + 1, :) = {bounded(['{<}' word last], C.letters), T.(lang{1}){k}}; %#ok<AGROW>
            end
        end
        C.oldEach.(lang{1}) = each;
        C.old.(lang{1}) = strjoin(each(:, 1), '|');
    end
end
P = C;
end

function p = bounded(p, letters)
% A pattern with its marks for the start {<} and the end {>} of a word written out.
p = strrep(strrep(p, '{<}', ['(?<![' letters '])']), '{>}', ['(?![' letters '])']);
end

function S = explained()
% The sentences of the explanations of the terms.
persistent C
if isempty(C)
    parts = cellfun(@sentencesOf, terms().explain_tr, 'UniformOutput', false);
    C = [parts{:}];
end
S = C;
end

function T = terms()
% data/terms.csv: the words of the app with their old names and explanations, as cells.
persistent C
if isempty(C)
    root = fileparts(fileparts(mfilename('fullpath')));
    R = gbd.lib.readLibrary(fullfile(root, 'data', 'terms.csv'), {});
    C = table();
    for name = R.Properties.VariableNames
        x = R.(name{1});
        x(ismissing(x)) = "";
        C.(name{1}) = cellstr(x);
    end
end
T = C;
end

% ---------------------------------------------------------------- sentences and words

function S = sentencesOf(s)
% The sentences of a text; a period of an abbreviation or an ordinal ends none.
P = patterns();
dot = char(8228);
s = regexprep(s, ['(?<![%' P.letters '])(s|p|pp|bkz|vb|vd|ör|örn|No|no|Fig|Eq|al|e\.g|i\.e|cf|St|Inc|Co|Dr|' ...
    'approx|ed|ve ark|Nr|Bl|ISO|h|min|max)\.(?=\s)'], ['$1' dot]);
s = regexprep(s, '(\d)\.(?=\s+[a-zçğıöşü])', ['$1' dot]);
% (a parenthesis in a class inside a lookaround ends the lookaround for MATLAB)
open = '(?:"|“|‘|\(|\[)?[A-ZÇĞİÖŞÜ0-9%•∞σεαβ]';
S = regexp(s, ['(?<=[.?!])\s+(?=' open ')|(?<=[.?!](?:"|”|\)))\s+(?=' open ')|\n+'], 'split');
S = strrep(strtrim(S), dot, '.');
S = S(~cellfun(@isempty, S));
end

function n = wordCount(s)
% The words of a sentence without its source line and the parentheses that hold a symbol,
% a unit, a number or a document.
P = patterns();
s = withoutSource(s);
[at, to] = regexp(s, '\([^()]*\)', 'start', 'end');
for k = numel(at):-1:1
    part = s(at(k):to(k));
    if numel(strsplit(strtrim(part))) <= 4 || matches(part, P.cite)
        s = [s(1:at(k) - 1) ' ' s(to(k) + 1:end)];
    end
end
w = strsplit(strtrim(s));
n = sum(~cellfun(@isempty, regexp(w, ['[' P.letters '0-9%]'], 'once')));
end

function s = undocumented(s, lang, place)
% The text of place without the parts that may hold an old name: the documents in
% parentheses, as a title keeps its own words, and the phrases of the rows D7not.
P = patterns();
[at, to] = regexp(s, ['\([^()]*(?:' P.cite ')[^()]*\)'], 'start', 'end');
for k = 1:numel(at)
    s(at(k):to(k)) = ' ';
end
for k = 1:numel(P.D7not.(lang))
    if isempty(P.places.D7not.(lang){k}) || matches(place, P.places.D7not.(lang){k})
        [at, to] = regexp(s, P.D7not.(lang){k}, 'start', 'end');
        for j = 1:numel(at)
            s(at(j):to(j)) = ' ';
        end
    end
end
end

function s = withoutSource(s)
s = regexprep(s, '(Kaynak|Source|Kaynaklar|Sources): .*$', '');
end

function w = lastWords(s, P)
% The words of a Turkish sentence of more than six words that may be its verb: the last,
% the last before its list (after a colon) and before its example; {} for a sentence that
% ends in a value.
w = {};
y = strtrim(regexprep(regexprep(s, 'Kaynak: .*$', ''), '\([^()]*\)', ' '));
if numel(regexp(y, ['[' P.letters ']+'], 'match')) <= 6 || endsWith(strtrim(s), ':') ...
        || matches(y, '[\d%][^\s]*( [^\s]{1,7})?[.!?]?["”]?$')
    return
end
ends = {y, extractPart(y, ': '), extractPart(y, ', örneğin')};
for k = 1:numel(ends)
    t = regexprep(lower_(ends{k}, 'tr'), ['[^' P.letters ']+$'], '');
    t = strsplit(t, ' ');
    w{end + 1} = t{end}; %#ok<AGROW>
end
end

function s = extractPart(s, mark)
k = strfind(s, mark);
if ~isempty(k)
    s = s(1:k(1) - 1);
end
end

function s = lower_(s, lang)
% Lower case of the language: the Turkish İ and I are i and ı.
if strcmp(lang, 'tr')
    s = strrep(strrep(s, 'İ', 'i'), 'I', 'ı');
end
s = lower(s);
end

function tf = matches(s, p)
tf = ~isempty(regexp(s, p, 'once'));
end

function s = around(s, at, n)
s = s(max(1, at - 30):min(end, at + n + 25));
end

function x = numbersOf(s, lang)
% The numbers of a text, sorted: without its symbols and the page numbers of documents,
% which differ between two editions.
P = patterns();
s = regexprep(s, '%[\d.$]*[a-zA-Z%]', ' ');
s = regexprep(s, ['(PDF )?(?<![' P.letters '])[sp]\. ?\d+([–-]\d+)?'], ' ');
s = regexprep(s, P.symbol, ' ');
s = regexprep(s, '(CFR|CS|AMC)[ -](\d+, )?(AMC )?\d+\.\d+', ' ');     % a paragraph of a regulation
s = regexprep(s, '(?<!\w)US \d[\d,]*', ' ');              % a patent: its number is written alike in both
if strcmp(lang, 'tr')
    s = strrep(regexprep(s, '(?<=\d)\.(?=\d{3}(?!\d))', ''), ',', '.');
else
    s = regexprep(s, '(?<=\d),(?=\d{3}(?!\d))', '');
end
x = sort(str2double(regexp(s, ['(?<![' P.letters '\d.])\d+(?:\.\d+)?'], 'match')));
end

% ---------------------------------------------------------------- the texts of a file

function [ids, tr, en, code] = textsOf(file)
% The texts of a table or of a code file: a name for each and its text per language ('' in
% the other language of a code file).
code = endsWith(file, '.m');
ids = {};
tr = {};
en = {};
if code
    fid = fopen(file, 'r');
    c = onCleanup(@() fclose(fid));
    [lines, texts] = literalsOf(native2unicode(fread(fid, Inf, '*uint8')', 'UTF-8'));
    langs = cellfun(@languageOf, texts, 'UniformOutput', false);
    if ~any(strcmp(langs, 'tr'))
        return
    end
    for k = find(~cellfun(@isempty, langs))
        ids{end + 1} = sprintf('line %d', lines(k)); %#ok<AGROW>
        pair = {'', ''};
        pair{1 + strcmp(langs{k}, 'en')} = texts{k};
        [tr{end + 1}, en{end + 1}] = pair{:}; %#ok<AGROW>
    end
    return
end
T = gbd.lib.readLibrary(file, {});
names = T.Properties.VariableNames;
key = cellstr(fillmissing(T.(names{1}), 'constant', ""));
if all(ismember({'id', 'tr', 'en'}, names))
    pairs = {'tr', 'en', ''};
else
    base = regexprep(names(endsWith(names, '_tr')), '_tr$', '');
    base = base(ismember(strcat(base, '_en'), names) & ~strcmp(base, 'old'));   % data/terms.csv
    pairs = [strcat(base, '_tr')', strcat(base, '_en')', strcat({' '}, base)'];
end
for j = 1:size(pairs, 1)
    ids = [ids; strcat(key, pairs(j, 3))]; %#ok<AGROW>
    tr = [tr; cellstr(fillmissing(T.(pairs{j, 1}), 'constant', ""))]; %#ok<AGROW>
    en = [en; cellstr(fillmissing(T.(pairs{j, 2}), 'constant', ""))]; %#ok<AGROW>
end
ids = reshape(ids, 1, []);
tr = reshape(tr, 1, []);
en = reshape(en, 1, []);
end

function lang = languageOf(t)
% The language of a literal of five words or more, '' for a formula, a pattern or a short
% text.
P = patterns();
lang = '';
if numel(strsplit(strtrim(t))) < 5 || matches(t, '\\(frac|sum|le|cdot|quad|text)|\(\?|gbd:\w')
    return
end
word = @(list) ['(?<![' P.letters '])(' list ')(?![' P.letters '])'];
english = matches(t, word('the|of|is|and|are|in|to|for|with|by|from|at'));
if matches(t, '[çğışöüÇĞİŞÖÜ]') || (matches(t, word('ve|bir|ile|için|bu|olarak|değil|daha|her|olan')) && ~english)
    lang = 'tr';
elseif english
    lang = 'en';
end
end

function [lines, texts] = literalsOf(src)
% The char literals of a MATLAB source, those of one bracket joined into one text; a value
% between two of them reads %s.
src = strrep(src, sprintf('\r\n'), newline);
n = numel(src);
lines = [];
texts = {};
stack = {{}};                               % per open bracket the literals read so far
starts = 0;
i = 1;
line = 1;
prev = ' ';
pending = false;
while i <= n
    c = src(i);
    if c == newline
        flush();
        line = line + 1;
        pending = false;
        prev = newline;
        i = i + 1;
    elseif c == '%' || strncmp(src(i:min(i + 2, n)), '...', 3)
        j = i - 1 + find(src(i:end) == newline, 1);
        if isempty(j)
            j = n + 1;
        end
        if c == '%'
            i = j;                          % the line ends as any other
        else
            i = j + 1;                      % the line goes on
            line = line + 1;
        end
    elseif c == '''' && ~any(regexp(prev, '[\w)\]}.'']'))
        j = i + 1;
        while src(j) ~= '''' || (j < n && src(j + 1) == '''')
            j = j + 1 + (src(j) == '''');
        end
        t = strrep(src(i + 1:j - 1), '''''', '''');
        if isempty(stack{end})
            starts(end) = line;
        elseif pending
            t = ['%s' t]; %#ok<AGROW>
        end
        stack{end}{end + 1} = t;
        pending = false;
        prev = '''';
        if numel(stack) > 1
            prev = ' ';
        end
        i = j + 1;
    elseif any(c == '([{')
        pending = false;                    % a call between two literals is a filled-in part
        stack{end + 1} = {}; %#ok<AGROW>
        starts(end + 1) = 0; %#ok<AGROW>
        prev = c;
        i = i + 1;
    elseif any(c == ')]}')
        flush();
        if numel(stack) > 1
            stack(end) = [];
            starts(end) = [];
        end
        pending = true;
        prev = c;
        i = i + 1;
    else
        if any(c == ',;')
            flush();
            pending = false;
        elseif isstrprop(c, 'alphanum')
            pending = true;
        end
        if ~isspace(c)
            prev = c;
        elseif numel(stack) > 1
            prev = ' ';
        end
        i = i + 1;
    end
end
flush();

    function flush()
        if ~isempty(stack{end})
            lines(end + 1) = starts(end);
            texts{end + 1} = [stack{end}{:}];
            stack{end} = {};
        end
    end
end
