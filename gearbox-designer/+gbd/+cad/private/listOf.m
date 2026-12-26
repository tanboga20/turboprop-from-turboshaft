function c = listOf(x)
%LISTOF The elements of a list of the part plan as a row of cells.
%   c = listOf(x) takes a struct array of any shape and what jsondecode makes of one: a
%   column, a scalar for one element, [] for none, cells for elements of unequal fields.

if isempty(x)
    c = cell(1, 0);
elseif iscell(x)
    c = reshape(x, 1, []);
else
    c = reshape(num2cell(x), 1, []);
end
end
