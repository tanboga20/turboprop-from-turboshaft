function t = lowerLabel(x)
%LOWERLABEL The label of an input inside a sentence, {tr, en}.
%   Shared by gbd.diff.chain, sentences, tables and datasets.

t = lowerFirst(labelOf(x));
end
