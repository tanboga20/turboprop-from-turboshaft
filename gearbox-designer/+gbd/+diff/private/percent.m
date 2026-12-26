function t = percent(x)
%PERCENT The share x as a percentage without its sign.
%   Shared by gbd.diff.chain, sentences, tables and datasets.

t = sign_(num(100 * abs(x)));
end
