function tf = closeTo(a, b)
%CLOSETO Whether two number arrays are the same within a relative 1e-9, NaN as NaN.

[a, b] = deal(a(:), b(:));
tf = numel(a) == numel(b) && isequal(isnan(a), isnan(b)) ...
    && all(abs(a - b) <= 1e-9 * max(abs(a), abs(b)) | isnan(a) | a == b);
end
