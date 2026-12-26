function s = cellWord(t, i, j, lang)
%CELLWORD The text a reader sees for a word cell of a table input.
%   s = gbd.ui.cellWord(t, i, j, lang) is the word of cell (i, j) of the table t in lang,
%   '' for a blank cell and the value itself when the dictionary has no word for it
%   (gbd.ui.columnWords); [] when column j holds numbers.

s = [];
if ~iscellstr(t.(j)) %#ok<ISCLSTR>
    return
end
s = t.(j){i};
[labels, values] = gbd.ui.columnWords(t, j, lang);
k = find(strcmp(values, s), 1);
if ~isempty(k)
    s = labels{k};
end
end
