function t = mass(x)
%MASS A mass [kg] as {tr, en} with one decimal.
%   Shared by gbd.diff.chain, sentences, tables and datasets.

t = {gbd.ui.fmt(x, 'tr', 'Decimals', 1), gbd.ui.fmt(x, 'en', 'Decimals', 1)};
end
