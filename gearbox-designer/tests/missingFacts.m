function missing = missingFacts(text, facts)
%MISSINGFACTS The facts a text does not say, each with the text; {} when it says them all.
%   missing = missingFacts(text, facts) looks each fact of facts up in text, a char or the
%   cell {tr, en}; verifySays gives the forms of a fact and calls this function.
%
%   Shared helper of the tests (not a test itself).

if ~iscell(facts)
    facts = {facts};
end
if iscell(text)
    langs = {'tr', 'en'};
else
    text = {text};
    langs = {''};                               % the language is not known: either format
end
missing = {};
for j = 1:numel(text)
    s = char(text{j});
    if isempty(strtrim(s))
        missing{end + 1} = ['no text ' langs{j}]; %#ok<AGROW>
        continue
    end
    for f = reshape(facts, 1, [])
        fact = f{1};
        if isstruct(fact)
            if isempty(langs{j})
                fact = [cellstr(fact.tr), cellstr(fact.en)];
            else
                fact = fact.(langs{j});
            end
        end
        if ~iscell(fact)
            fact = sameWords(fact);
        end
        if ~any(cellfun(@(x) says(s, x, langs{j}), fact))
            missing{end + 1} = ['does not say ' strjoin(cellfun(@shown, fact, 'UniformOutput', false), ' or ') ...
                ': "' s '"']; %#ok<AGROW>
        end
    end
end
end

function words = sameWords(fact)
% The fact and, for a word, every word that names the same thing.
persistent groups
if isempty(groups)
    folder = fileparts(mfilename('fullpath'));
    S = gbd.lib.readLibrary(fullfile(folder, 'fixtures', 'same_words.csv'), {});
    T = gbd.lib.readLibrary(fullfile(fileparts(folder), 'data', 'terms.csv'), {});
    T = fillmissing(T, 'constant', "");
    rows = [S.tr; S.en; T.tr + "|" + T.old_tr; T.en + "|" + T.old_en];
    groups = cellfun(@(r) regexprep(strsplit(r, '|'), '!$', ''), cellstr(rows), 'UniformOutput', false);
    groups = cellfun(@(g) g(~cellfun(@isempty, g)), groups, 'UniformOutput', false);
end
words = {fact};
if ischar(fact) || isstring(fact)
    for g = reshape(groups(cellfun(@(g) any(strcmpi(g, fact)), groups)), 1, [])
        words = [words, g{1}]; %#ok<AGROW>
    end
    words = unique(words, 'stable');
end
end

function tf = says(s, fact, lang)
if isnumeric(fact)
    tf = any(arrayfun(@(x) givesNumber(s, x, lang), fact(:)'));
    return
end
fact = char(fact);
forms = unique({fact, gbd.ui.prose(fact, 'plain')});
% a Turkish capital İ or I is an i or ı of the word
turkish = @(x) lower(strrep(strrep(x, 'İ', 'i'), 'I', 'ı'));
texts = unique({s, gbd.ui.prose(s, 'plain'), turkish(s)});
tf = false;
for x = forms
    % a digit, a unit or a symbol stands alone, a word of three letters or more may take
    % an ending (mil: milinin)
    before = '';
    after = '';
    if ~isempty(regexp(x{1}, '^[\w]', 'once'))
        before = '(?<![\w]|\d[.,])';
    end
    if numel(x{1}) <= 2 || strcmp(x{1}, 'rpm') || ~isempty(regexp(x{1}, '\d$|^(?=.{3}$).*[^a-zçğıöşü]', 'once'))
        after = '(?![\w]|[.,]\d)';
    end
    pattern = [before regexptranslate('escape', x{1}) after];
    tf = tf || any(~cellfun(@isempty, regexp(texts, pattern, 'once', 'ignorecase')));
end
end

function tf = givesNumber(s, x, lang)
% Whether a number of s, in the format of lang ('' for either), is x rounded to its digits.
if isempty(lang)
    tf = givesNumber(s, x, 'tr') || givesNumber(s, x, 'en');
    return
end
if strcmp(lang, 'tr')
    [group, mark] = deal('.', ',');
else
    [group, mark] = deal(',', '.');
end
found = regexp(s, ['(?<![\w' group mark '])[-−]?\d+(?:\' group '\d{3})*(?:\' mark '\d+)?(?![\' group mark ']?\d)'], 'match');
tf = false;
for f = found
    t = strrep(strrep(f{1}, group, ''), mark, '.');
    digits = numel(extractAfter([t '.'], '.')) - contains(t, '.');
    v = str2double(strrep(t, '−', '-'));
    tf = tf || abs(v - x) <= 0.5 * 10^-digits * (1 + 1e-9);
end
end

function s = shown(fact)
if isnumeric(fact)
    s = mat2str(fact);
else
    s = ['''' char(fact) ''''];
end
end
