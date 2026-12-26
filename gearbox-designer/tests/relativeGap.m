function gap = relativeGap(a, b)
%RELATIVEGAP How far each number of a is from that of b, relative to the larger of them.
%   gap = relativeGap(a, b) is |a - b| / max(|a|, |b|) of two arrays of one size, 0 where
%   both are the same number, both zero, the same infinity or both NaN, and Inf where only
%   one of the two is finite or only one is a number.
%
%   Shared helper of the tests (not a test itself).

gap = abs(a - b) ./ max(abs(a), abs(b));
gap(isnan(gap) | isinf(a) ~= isinf(b)) = Inf;
gap(a == b | (isnan(a) & isnan(b))) = 0;
end
