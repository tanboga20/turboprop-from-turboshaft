function F = form(word, lang)
%FORM The pattern that finds a word of the glossary in a text.
%   F = gbd.terms.form(word, lang) is a struct with the fields
%     word      the word
%     pattern   a regular expression, the same for MATLAB and for the window's script
%               (data/terms.js), without capturing groups. It is used between the bounds of
%               a word (gbd.terms.bounds)
%     symbol    the word as a symbol in its source form ('K_γ', 'C'), '' for any other word
%     keys      letters of which every text that holds the word holds at least one: a quick
%               look before the expression (gbd.terms.find)
%   word is one of
%     a symbol       'K_γ', 'a_ISO', 'σ_Hlim', 'C': found with its subscript written, run on
%                    or typeset (K_γ, Kγ), also with the number or the further subscript of
%                    one part (F_t1, S_H,min). A symbol whose run-on form could be a word (m_n:
%                    mn) or that is a single letter is found run on only in parentheses
%     a standard     'ISO 281', 'ISO 6336-2', 'VDI 2230': found with its year too, and a
%                    standard given without a part with any part
%     an abbreviation or a name in capitals ('FEA', 'DN', 'HRC'): as it is
%     any other word or words ('kritik devir', 'critical speed'): with a capital first letter
%                    and with the endings of lang. A '!' at its end allows no ending
%   A list of a thousand words is read at each start of the app, so the forms are told apart
%   by simple looks at the letters and few expressions.

word = strtrim(char(word));
gap = ['[\s' char(160) ']+'];                       % a space, also one that does not break
F = struct('word', word, 'pattern', '', 'symbol', '', 'keys', {{word}});
if isempty(word)
    return
end
if word(end) == '!'
    F.word = word(1:end - 1);
    F.pattern = first(strrep(escaped(F.word), ' ', gap));
    F.keys = {inner(F.word, 1)};
    return
end
if any(word == '_') || numel(word) == 1 || (numel(word) <= 3 && any(word > 879))
    if ~isempty(regexp(word, '^[A-Za-zα-ωΑ-Ω]{1,3}(_\{?[A-Za-z0-9α-ωΑ-Ω,]+\}?)?$', 'once'))
        [F.pattern, F.symbol, F.keys] = symbol(word);
        return
    end
end
if any(word >= '0' & word <= '9') && word(1) >= 'A' && word(1) <= 'Z'
    s = regexp(word, '^([A-Z][A-Z/]+(?: [A-Z]+)*)[ -]([A-Z]?\d[\d.]*)((?:-\d+)*)$', 'tokens', 'once');
    if ~isempty(s)
        parts = '';
        if isempty(s{3})
            parts = '(?:-\d{1,3}(?!\d))*';
        end
        F.pattern = [strrep(s{1}, ' ', gap) '[\s' char(160) '-]+' escaped(s{2}) s{3} parts ...
            '(?::\d{4}(?:-\d\d)?)?'];
        F.keys = {[s{2} s{3}]};
        return
    end
end
if isempty(regexp(word, '[a-zçğıöşü]{3}', 'once'))  % capitals and numbers: as it is
    F.pattern = strrep(escaped(word), ' ', gap);
    F.keys = {strtok(word, ' ')};
    return
end
k = find(word == ' ', 1, 'last');
if isempty(k)
    k = 0;
end
F.pattern = first([strrep(escaped(word(1:k)), ' ', gap) ending(word(k + 1:end), lang, k > 0)]);
F.keys = {inner(strtok(word, ' '), 2)};
end

function s = inner(w, cut)
% The letters of a word that no ending and no capital changes; '' for a short one.
s = w(2:max(1, end - cut));
end

function s = escaped(s)
if any(ismember(s, '\^$.|?*+(){}[]'))
    s = regexprep(s, '([\\^$.|?*+(){}\[\]])', '\\$1');
end
end

function [p, s, keys] = symbol(word)
% The forms of a symbol: with its subscript written (K_γ; the window's script reads a
% typeset subscript so too), run on where that is no word, a single letter in parentheses.
s = word(word ~= '{' & word ~= '}');
k = find(s == '_', 1);
if isempty(k)
    [base, sub] = deal(s, '');
else
    [base, sub] = deal(s(1:k - 1), s(k + 1:end));
end
more = '(?:,?[1-9])?(?:,[A-Za-z0-9=αβγ]+)*';
same = @(x) strrep(strrep(x, 'μ', '[μµ]'), 'Δ', '[Δ∆]');
in = ['(?<=\()' same([base sub]) more '(?=[),;])'];
keys = {[base '_' sub], [base sub]};
if isempty(sub)
    keys = {['(' base]};
    if numel(base) == 1 && base < 880
        p = in;
    else
        p = [same(base) more];
        keys = {base};
    end
elseif any([base sub] >= 'A' & [base sub] <= 'Z') || any([base sub] > 879)
    p = [same(base) '_?' same(sub) more];
else
    p = ['(?:' same(base) '_' same(sub) more '|' in ')'];
end
if any(word == 'μ' | word == 'Δ')
    keys = {''};
end
end

function p = first(p)
% The first letter small or capital, of either alphabet.
c = p(1);
if c == 'i'
    p = ['[iİI]' p(2:end)];
elseif c == 'ı'
    p = ['[ıI]' p(2:end)];
elseif (c >= 'a' && c <= 'z') || any(c == 'çğöşü')
    p = ['[' c upper(c) ']' p(2:end)];
end
end

function p = ending(w, lang, several)
% The last word with its endings. Turkish: the possessive ending of a compound (dayanım
% payı, emniyet katsayısı) gives way to the plural's and the cases, and k, p, ç, t at the end
% of the stem may soften (dayanım payları, limit yükün, eksen aralığına).
if strcmp(lang, 'en')
    p = [escaped(w) '(?:e?s)?(?:[''’]s)?'];
    return
end
high = 'ıiuü';
if several && numel(w) > 3 && any(w(end) == high)
    if numel(w) > 4 && w(end - 1) == 's' && any(w(end - 2) == 'aeıioöuü')
        w = w(1:end - 2);
    elseif ~any(w(end - 1) == 'aeıioöuü')
        w = w(1:end - 1);
    end
end
last = w(end);
stem = escaped(w);
soft = 'kpçtğbcd';
j = find(soft == last, 1);
if ~isempty(j)
    j = mod(j - 1, 4) + 1;
    stem = [stem(1:end - 1) '[' soft(j) soft(j + 4) ']'];
end
p = [stem '(?:l[ae]r)?(?:s?[ıiuü])?(?:n?[ıiuü]n|[ny]?[ıiuüae]|n?[dt][ae]n?|[ny]?l[ae]|c[ae])?(?:ki)?(?:d[ıiuü]r)?'];
end
