function [s, t] = apartMass(a, b)
%APARTMASS Two masses [kg] side by side as {tr, en}: one decimal, more where they would read
%   alike, the same number in both. Shared by gbd.diff.chain, sentences, tables and datasets.

for d = 1:6
    text = @(x) {gbd.ui.fmt(x, 'tr', 'Decimals', d), gbd.ui.fmt(x, 'en', 'Decimals', d)};
    [s, t] = deal(text(a), text(b));
    if a == b || ~strcmp(s{1}, t{1})
        return
    end
end
end
