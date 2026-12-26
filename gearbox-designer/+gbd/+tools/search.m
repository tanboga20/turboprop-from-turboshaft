function ids = search(T, query, lang)
%SEARCH The tools that match a query of the Ctrl+K search, best first.
%   ids = gbd.tools.search(T, query, lang) searches the tools T (catalog entries,
%   gbd.tools.catalog) for the text query in the language lang ('tr' or 'en'): their
%   titles, summaries and keywords in that language, compared by gbd.tools.searchKey
%   (case and the i of Turkish folded). ids is a 1xN cell of the ids that match: first
%   those whose title starts with the query, then those whose title holds it, then
%   those whose summary or a keyword holds it, each in the order of T. A blank query
%   gives every tool in the order of T.

ids = reshape({T.id}, 1, []);
q = gbd.tools.searchKey(strtrim(char(query)));
if isempty(q)
    return
end
rank = inf(1, numel(T));
for k = 1:numel(T)
    title = gbd.tools.searchKey(T(k).(['title_' lang]));
    words = [{T(k).(['summary_' lang])}, reshape(cellstr(T(k).(['keywords_' lang])), 1, [])];
    if startsWith(title, q)
        rank(k) = 1;
    elseif contains(title, q)
        rank(k) = 2;
    elseif any(contains(cellfun(@gbd.tools.searchKey, words, 'UniformOutput', false), q))
        rank(k) = 3;
    end
end
[r, order] = sort(rank);                % stable: the order of T within a rank
ids = ids(order(isfinite(r)));
end
