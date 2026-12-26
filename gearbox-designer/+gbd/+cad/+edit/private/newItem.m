function s = newItem(type, k, varargin)
%NEWITEM One item of an editable part, every size NaN until it is given.
%   s = newItem(type, k, name, value, ...): the item of the type with the number k; its id
%   is the type with the number, 'step3'. s = newItem() is the empty list with the fields.

NUMBERS = {'d', 'd2', 'L', 'z', 'c', 'r', 'n', 'a', 'b', 't', 'm', 'p'};
fields = [{'id', 'type', 'on', 'side', 'form'}, NUMBERS];
if nargin == 0
    s = cell2struct(cell(numel(fields), 0), fields, 1);
    s = reshape(s, 1, 0);
    return
end
s = cell2struct([{sprintf('%s%d', type, k); type; ''; ''; ''}; num2cell(NaN(numel(NUMBERS), 1))], fields, 1);
for j = 1:2:numel(varargin)
    s.(varargin{j}) = varargin{j + 1};
end
end
