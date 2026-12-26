function t = limitOf(c)
%LIMITOF The limit of a check as it is, with its unit.
%   Shared by gbd.diff.chain, sentences, tables and datasets.

t = strcat(num(c.limit, 6), unitOf(c.unit));
end
