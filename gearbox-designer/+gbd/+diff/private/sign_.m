function t = sign_(t)
%SIGN_ A number as a percentage: %10 and 10%.
%   Shared by gbd.diff.chain, sentences, tables and datasets.

t = {['%' t{1}], [t{2} '%']};
end
