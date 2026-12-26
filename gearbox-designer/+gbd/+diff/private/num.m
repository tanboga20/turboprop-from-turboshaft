function t = num(x, digits)
%NUM A number with three significant digits, or as many as digits asks.
%   Shared by gbd.diff.chain, sentences, tables and datasets.

if nargin < 2
    digits = 3;
end
t = {gbd.ui.fmt(x, 'tr', 'Significant', digits), gbd.ui.fmt(x, 'en', 'Significant', digits)};
end
