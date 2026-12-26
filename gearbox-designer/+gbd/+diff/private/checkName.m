function t = checkName(c, stages)
%CHECKNAME The quantity of a check in words, {tr, en}, or its symbol.
%   Shared by gbd.diff.chain, sentences, tables and datasets.

[tr, en] = gbd.diff.quantity(c.name, c.step, stages);
if isempty(tr)
    [tr, en] = deal(gbd.ui.sym(c.name, 'plain'));
end
t = {tr, en};
end
