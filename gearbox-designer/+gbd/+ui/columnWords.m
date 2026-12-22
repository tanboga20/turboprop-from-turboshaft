function [labels, values] = columnWords(t, j, lang)
%COLUMNWORDS The words column j of a table input can hold, for a list to choose from.
%   [labels, values] = gbd.ui.columnWords(t, j, lang) reads the custom variable property
%   words of the table t: '' for a column of numbers, else the prefix of its dictionary
%   rows. A cell of such a column holds a value, a short name that is the same in both
%   languages (so a project file keeps it); a reader sees the dictionary text
%   <prefix><value>. values are the values in the order of the dictionary, labels their
%   texts in lang; both {} for a column of numbers.

[labels, values] = deal({});
own = t.Properties.CustomProperties;
if ~isprop(own, 'words') || isempty(own.words{j})
    return
end
T = gbd.ui.str(lang);
ids = reshape(fieldnames(T), 1, []);
ids = ids(startsWith(ids, own.words{j}));
values = extractAfter(ids, own.words{j});
labels = cellfun(@(id) T.(id), ids, 'UniformOutput', false);
end
