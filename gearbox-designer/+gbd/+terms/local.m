function D = local(symbols, lang, page)
%LOCAL The symbols of one page as entries beside the glossary, for the window's script.
%   D = gbd.terms.local(symbols, lang, page) reads the symbols a page itself defines, a struct
%   array with the fields
%     symbol   in source form ('S_H', '\sigma_{Hlim}', 'C')
%     label    its name in lang, as the page shows it
%     unit     its unit, '' or '–' for none
%     help     a further explanation in lang, '' for none
%     value    its value now as text with its unit, '' for none
%   and gives, for jsonencode, D.entries and D.forms as gbd.terms.windowData has them and
%   D.symbols, the names a formula is searched for; the script typesets the texts. The explanation of a symbol is its name on
%   the page, its unit and its value, and before them the glossary's text when the glossary
%   means the same by it: when its entry is of this page, or names the label. So a symbol that
%   stands for two things (S_H, pitting of a gear or slipping of a bolted flange) is explained
%   as the open page uses it, and no page needs a row in the glossary for its own symbols.

persistent kept                                 % what does not change with the values
if isempty(kept)
    kept = containers.Map('KeyType', 'char', 'ValueType', 'any');
end
here = ['<p class="here"><span>' gbd.ui.esc(gbd.ui.str('terms_here', lang)) '</span> '];
kind = gbd.ui.esc(gbd.ui.str('terms_kind_symbol', lang));
entries = {};
forms = {};
names = {};
for s = reshape(symbols, 1, [])
    key = strjoin({lang, page, char(s.symbol), char(s.label), char(s.help)}, char(1));
    if ~isKey(kept, key)
        kept(key) = fixed(s, lang, page);
    end
    e = kept(key);
    if isempty(e.name) || any(strcmp(names, e.name))
        continue                                % several symbols in one, or a relation
    end
    names{end + 1} = e.name; %#ok<AGROW>
    value = '';
    if ~isempty(s.value)
        value = [' = ' gbd.ui.esc(s.value)];
    end
    entries{end + 1} = struct('id', e.id, 'own', gbd.ui.esc(e.id), 'title', gbd.ui.esc(e.name), 'kind', kind, ...
        'text', [e.before here e.label value '</p>' e.after], 'page', '', 'pageText', '', ...
        'known', e.known, 'where', {{}}); %#ok<AGROW>
    forms{end + 1} = {e.pattern, {numel(entries) - 1}, numel(e.name)}; %#ok<AGROW>
end
D = struct('entries', {entries}, 'forms', {forms}, ...
    'symbols', {arrayfun(@(r) {names{r}, {r - 1}}, 1:numel(names), 'UniformOutput', false)});
end

function e = fixed(s, lang, page)
% The name, the pattern and the texts of a symbol; no name for what is no single symbol.
e = struct('name', plainName(s.symbol), 'id', '', 'pattern', '', 'before', '', 'label', '', ...
    'after', '', 'known', false);
name = e.name;
if isempty(name) || ~isempty(regexp(name, '[^A-Za-zα-ωΑ-Ω0-9_,*′]', 'once'))
    e.name = '';
    return
end
f = gbd.terms.form(name, lang);
e.pattern = f.pattern;
T = gbd.terms.list();
known = symbolsOfTheGlossary(T, lang);
base = name;                                    % S_H1 and S_H,min are S_H of one part
while ~isKey(known, base) && contains(base, '_') && ~isempty(regexp(base, '(,[^,]*|[1-9])$', 'once'))
    base = regexprep(regexprep(base, '(,[^,]*|[1-9])$', ''), '_$', '');
end
same = [];
if isKey(known, base)
    same = known(base);
    own = arrayfun(@(t) strcmp(t.page, page) || any(strcmp(t.where, page)), T(same));
    means = arrayfun(@(t) isempty(t.where) && contains(lower(t.(['explain_' lang])), firstWords(s.label)), T(same));
    if any(own)
        same = same(own);
    else
        same = same(means);
    end
end
e.id = name;
if ~isempty(same)
    e.id = T(same(1)).tr;
    e.known = true;
    e.before = ['<p>' gbd.ui.esc(T(same(1)).(['explain_' lang])) '</p>'];
elseif ~isempty(s.help)
    e.after = ['<p>' gbd.ui.esc(s.help) '</p>'];
end
e.label = gbd.ui.esc(s.label);
if ~isempty(s.unit) && ~strcmp(s.unit, '–') && isempty(s.value)
    e.label = [e.label ' [' gbd.ui.esc(s.unit) ']'];
end
end

function s = plainName(s)
% The source form with an underscore and Greek letters: '\sigma_{Hlim}' as σ_Hlim. A backslash
% that is left marks a relation (x_2 \pm x_1), which is no symbol.
persistent names signs
if isempty(names)
    G = gbd.terms.greek();
    names = strcat('\', fieldnames(G));
    signs = struct2cell(G);
end
s = char(s);
if any(s == '\')
    for k = 1:numel(names)
        s = strrep(s, names{k}, signs{k});
    end
end
s = s(~ismember(s, '{}^'));
end

function s = firstWords(label)
% The label up to its first comma or parenthesis, small letters.
s = lower(strtrim(regexprep(label, '\s*[,(:].*$', '')));
end

function M = symbolsOfTheGlossary(T, lang)
% The numbers of the entries of each symbol, by its source form; kept per language.
persistent C
if isempty(C)
    C = struct();
end
if ~isfield(C, lang)
    M = containers.Map('KeyType', 'char', 'ValueType', 'any');
    for k = 1:numel(T)
        for f = T(k).(['forms_' lang])
            if ~isempty(f.symbol)
                if ~isKey(M, f.symbol)
                    M(f.symbol) = [];
                end
                M(f.symbol) = [M(f.symbol), k];
            end
        end
    end
    C.(lang) = M;
end
M = C.(lang);
end
