function [s, t] = apart(a, b, digits)
%APART Two numbers side by side: three significant digits, or at least as many as digits asks,
%   more where they would read alike.
%   Shared by gbd.diff.chain, sentences, tables and datasets.

if nargin < 3
    digits = 3;
end
for digits = digits:8
    [s, t] = deal(num(a, digits), num(b, digits));
    if a == b || ~strcmp(s{1}, t{1})
        return
    end
end
end
