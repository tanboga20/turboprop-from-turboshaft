function d = differences(a, b, skip, at)
%DIFFERENCES Where two results differ, bit for bit.
%   d = differences(a, b) is a cellstr of the places in which a and b are not the same, {} when they are. Of
%   functions the text counts and not what they hold: two handles made one after the other are never equal.
%   Fields with a name of skip, a cellstr, are left out wherever they are (times that were measured).
%   Shared helper of the tests (not a test itself).

if nargin < 3
    skip = {};
end
if nargin < 4
    at = '';
end
d = {};
if isequaln(a, b)
    return
end
if ~strcmp(class(a), class(b)) || ~isequal(size(a), size(b))
    d = {sprintf('%s: %s %s, %s %s', at, class(a), mat2str(size(a)), class(b), mat2str(size(b)))};
elseif isstruct(a)
    f = fieldnames(a);
    if ~isequal(sort(f), sort(fieldnames(b)))
        d = {[at ': other fields ' strjoin(setxor(f, fieldnames(b)), ', ')]};
        return
    end
    f = setdiff(f, skip);
    for k = 1:numel(a)
        for j = 1:numel(f)
            d = [d, differences(a(k).(f{j}), b(k).(f{j}), skip, sprintf('%s(%d).%s', at, k, f{j}))]; %#ok<AGROW>
        end
        if numel(d) > 20
            return
        end
    end
elseif iscell(a)
    for k = 1:numel(a)
        d = [d, differences(a{k}, b{k}, skip, sprintf('%s{%d}', at, k))]; %#ok<AGROW>
        if numel(d) > 20
            return
        end
    end
elseif isa(a, 'function_handle')
    if ~strcmp(func2str(a), func2str(b))
        d = {[at ': another function']};
    end
elseif isnumeric(a) && numel(a) < 5
    d = {sprintf('%s: %s, %s', at, mat2str(a, 17), mat2str(b, 17))};
else
    d = {[at ': other values']};
end
end
