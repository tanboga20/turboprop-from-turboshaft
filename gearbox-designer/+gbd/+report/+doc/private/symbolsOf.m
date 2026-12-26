function s = symbolsOf(tree)
%SYMBOLSOF The symbols of a formula tree (parseFormula), each once, in their order.
if strcmp(tree.op, 'sym')
    s = {tree.text};
    return
end
s = {};
for k = 1:numel(tree.args)
    s = [s, symbolsOf(tree.args{k})]; %#ok<AGROW>
end
s = unique(s, 'stable');
end
