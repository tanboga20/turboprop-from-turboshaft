function t = signed(x)
%SIGNED A number as {tr, en} with its sign.
%   Shared by gbd.diff.chain, sentences, tables and datasets.

s = {'−'};
if x >= 0
    s = {'+'};
end
t = strcat(s, num(abs(x)));
end
