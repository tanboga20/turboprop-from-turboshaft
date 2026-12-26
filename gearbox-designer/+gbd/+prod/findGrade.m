function [ids, near] = findGrade(text)
%FINDGRADE The materials a name stands for.
%   ids = gbd.prod.findGrade(text)          cellstr (1xN) of ids for gbd.prod.grade
%   [ids, near] = gbd.prod.findGrade(text)  near(k) true where the name belongs to a close
%                                           steel, not to this one (an alias with '~')
%
%   text is a name, another name, a Werkstoff, UNS, AMS or EN number. Upper and lower case,
%   spaces, hyphens and points do not matter: '17crnimo6', 'AMS-6265', '1.6587'. The grades
%   the name fits exactly come first, those it is only close to after them. When there is
%   neither, the grades with a name that holds the text, from three characters on
%   ('pyro'). {} when nothing fits.

ids = {};
near = false(1, 0);
key = plain(text);
if isempty(key)
    return
end
T = gbd.prod.grade();
[same, close, holds] = deal(false(1, height(T)));
for k = 1:height(T)
    names = [T.id(k), T.name(k), T.aliases(k), T.wnr(k), T.uns(k), T.ams(k), T.en(k)];
    names = strtrim(split(join(names(names ~= ""), ","), ","));
    other = startsWith(names, "~");
    all = cellfun(@plain, cellstr(names), 'UniformOutput', false);
    same(k) = any(strcmp(all(~other), key));
    close(k) = any(strcmp(all(other), key)) && ~same(k);
    holds(k) = numel(key) >= 3 && any(contains(all(~other), key));
end
if ~any(same | close)
    same = holds;
end
order = [find(same), find(close)];
ids = reshape(cellstr(T.id(order)), 1, []);
near = [false(1, nnz(same)), true(1, nnz(close))];
end

function s = plain(s)
% A name without case, spaces and marks.
s = regexprep(lower(char(s)), '[^a-z0-9]', '');
end
