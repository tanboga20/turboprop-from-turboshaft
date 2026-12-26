function [k, at, s] = find(text, lang, page)
%FIND The words of the glossary in a text.
%   k = gbd.terms.find(text, lang) are the numbers of the elements of gbd.terms.list whose
%   word (or a further form of it) stands in text, a text of the app in lang ('tr' or 'en')
%   or HTML; each once, in the order of the text. The longest word wins where two begin at
%   the same letters: "ISO 281" does not find "ISO", "kaymalı yatak" not "yatak".
%   k = gbd.terms.find(text, lang, page) reads a word of two meanings as the page of the
%   tool page uses it ("interference" on the page of the shaft-hub joints); without page, or
%   on a page that has no meaning of its own, it has its common one.
%   Page '*' takes every meaning of a word, whatever its pages.
%   [k, at, s] = ... also gives every place, a row [first last number] per word found, in s,
%   the text as it was searched: without tags and braces, a subscript after an underscore.
%   The window's own script finds the words in the same way (data/terms.js).

if nargin < 3
    page = '';
end
T = gbd.terms.list();
F = ordered(lang);
s = plain(char(text));
[before, after] = gbd.terms.bounds();
free = true(1, numel(s));
at = zeros(0, 3);
for j = 1:numel(F)
    f = F(j);
    there = false;
    for key = f.keys                                     % quicker than the expression
        there = there || isempty(key{1}) || ~isempty(strfind(s, key{1})); %#ok<STREMP>
    end
    if ~there || ~counts(T(f.entry), F, T, page, f)
        continue
    end
    [a, b] = regexp(s, [before '(?:' f.pattern ')' after], 'start', 'end');
    for m = 1:numel(a)
        if all(free(a(m):b(m)))
            free(a(m):b(m)) = false;
            at(end + 1, :) = [a(m), b(m), f.entry]; %#ok<AGROW>
        end
    end
end
at = sortrows(at);
k = reshape(unique(at(:, 3), 'stable'), 1, []);
end

function tf = counts(t, F, T, page, f)
% Whether the entry t counts on page: one with pages of its own only there, a common one
% where no other entry with the same form has a meaning of its own.
if ~isempty(t.where)
    tf = strcmp(page, '*') || any(strcmp(t.where, page));
    return
end
tf = true;
if ~isempty(page) && ~strcmp(page, '*') && f.shared
    same = F(strcmp({F.pattern}, f.pattern));
    tf = ~any(arrayfun(@(x) any(strcmp(T(x.entry).where, page)), same));
end
end

function F = ordered(lang)
% Every form of the glossary in lang, the longest word first, with the number of its entry and
% whether another entry is found by the same pattern (shared).
persistent C
if isempty(C)
    C = struct();
end
if ~isfield(C, lang)
    T = gbd.terms.list();
    F = [T.(['forms_' lang])];
    entry = num2cell(repelem(1:numel(T), arrayfun(@(t) numel(t.(['forms_' lang])), T)));
    [F.entry] = entry{:};
    [~, ~, same] = unique({F.pattern});
    many = accumarray(same(:), 1) > 1;
    shared = num2cell(many(same)');
    [F.shared] = shared{:};
    [~, order] = sort(cellfun(@numel, {F.word}), 'descend');
    C.(lang) = F(order);
end
F = C.(lang);
end

function s = plain(s)
% The letters of a text as a reader sees them, a subscript after an underscore: no tags, no
% braces of TeX, a Greek letter for its name.
if contains(s, '<')
    s = regexprep(s, '<(style|script)[^>]*>.*?</\1>', ' ', 'ignorecase');
    s = regexprep(s, '<sub>', '_');
    s = regexprep(s, '<sup>', '^');
    s = regexprep(s, '</?(b|i|em|strong|span|code|a|u|sub|sup|small)(?=[\s>])[^>]*>', '');
    s = regexprep(s, '<[^>]*>', newline);
end
if contains(s, '&')
    s = regexprep(s, {'&nbsp;', '&lt;', '&gt;', '&quot;', '&#39;', '&amp;'}, {' ', '<', '>', '"', '''', '&'});
end
if contains(s, '\') || contains(s, '{')
    names = {'alpha', 'beta', 'gamma', 'delta', 'varepsilon', 'epsilon', 'eta', 'theta', 'lambda', 'mu', 'nu', ...
        'rho', 'sigma', 'tau', 'varphi', 'phi', 'psi', 'omega', 'Delta', 'Omega'};
    signs = {'α', 'β', 'γ', 'δ', 'ε', 'ε', 'η', 'θ', 'λ', 'μ', 'ν', 'ρ', 'σ', 'τ', 'φ', 'φ', 'ψ', 'ω', 'Δ', 'Ω'};
    for k = 1:numel(names)
        s = strrep(s, ['\' names{k}], signs{k});
    end
    s = regexprep(s, '[{}]', '');
end
end
