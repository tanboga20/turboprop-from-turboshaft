function tf = near(a, b)
%NEAR Two numbers, or rows, the same within 1e-9 of the larger.
%   Shared by gbd.diff.chain, sentences, tables and datasets.

tf = isequal(size(a), size(b)) && all(a == b | isnan(a) & isnan(b) | abs(a - b) < 1e-9 * max(abs(a), abs(b)));
end
