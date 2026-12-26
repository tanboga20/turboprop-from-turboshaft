function k = search(text, lang)
%SEARCH The entries of the glossary for a search text, the best first.
%   k = gbd.terms.search(text, lang) are the numbers of the elements of gbd.terms.list whose
%   word, further form or explanation in lang holds text, small and capital letters and
%   the Turkish letters read alike (gbd.tools.searchKey): first the words that begin with it,
%   then those that hold it, then the explanations. A symbol is found by its plain form too
%   (KHb is not K_Hβ, KHβ is). '' gives every entry by name.

persistent orders
T = gbd.terms.list();
if ~isfield(orders, lang)
    [~, orders.(lang)] = sort(sortKeys({T.(lang)}));
end
order = orders.(lang);
if isempty(strtrim(char(text)))
    k = order;
    return
end
wanted = gbd.tools.searchKey(regexprep(strtrim(char(text)), '[_{}]', ''));
[keys, explained] = searched(T, lang);
rank = inf(1, numel(T));
for j = 1:numel(T)
    words = keys{j};
    if any(strcmp(words(1:2), wanted))
        rank(j) = 1;
    elseif any(startsWith(words(1:2), wanted))
        rank(j) = 2;
    elseif any(startsWith(words, wanted))
        rank(j) = 3;
    elseif any(contains(words, wanted))
        rank(j) = 4;
    elseif contains(explained{j}, wanted)
        rank(j) = 5;
    end
end
[~, best] = sort(rank(order));                   % by name within a rank
k = order(best);
k = k(isfinite(rank(k)));
end

function [keys, explained] = searched(T, lang)
% The words and the explanation of each entry as the search compares them; kept per language.
persistent C
if ~isfield(C, lang)
    keys = cell(1, numel(T));
    for j = 1:numel(T)
        words = [{T(j).tr, T(j).en}, {T(j).(['forms_' lang]).word}];
        keys{j} = cellfun(@gbd.tools.searchKey, regexprep(words, '[_{}]', ''), 'UniformOutput', false);
    end
    C.(lang) = struct('keys', {keys}, 'explained', {cellfun(@gbd.tools.searchKey, {T.(['explain_' lang])}, ...
        'UniformOutput', false)});
end
[keys, explained] = deal(C.(lang).keys, C.(lang).explained);
end

function s = sortKeys(s)
% The letters words are ordered by: small ones, the Turkish letters after their own, the
% symbols with Greek letters last.
s = lower(regexprep(s, '[_{}]', ''));
from = 'çğıöşü';
to = {'c~', 'g~', 'h~', 'o~', 's~', 'u~'};
for j = 1:numel(from)
    s = strrep(s, from(j), to{j});
end
s = regexprep(s, '^(?=[α-ωΑ-Ω])', '~');
end
