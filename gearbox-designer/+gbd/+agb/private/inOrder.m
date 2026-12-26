function o = inOrder(value, varargin)
%INORDER The order of trains or places by their estimate, the same on every computer.
%   o = inOrder(value) sorts the column or row value upwards, in steps of a thousandth: 1 g of a
%   mass, 1 um of a length. Inside one step the order of the list decides, not the last digits,
%   which differ from processor to processor.
%   o = inOrder(value, key) lets the rows of key decide there first: whole numbers and modules of
%   the train, NaN for none.
key = zeros(numel(value), 0);
if nargin > 1
    key = fillmissing(varargin{1}, 'constant', -1);
end
[~, o] = sortrows([round(value(:), 3), key]);
o = reshape(o, size(value));
end
