function tf = isBlank(x)
%ISBLANK A value that is not given: [] or NaN.
%   Shared by gbd.diff.chain, sentences, tables and datasets.

tf = isempty(x) || isnumeric(x) && isscalar(x) && isnan(x);
end
