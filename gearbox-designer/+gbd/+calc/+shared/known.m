function v = known(kind, key, make, most)
%KNOWN A small result that a search asks for thousands of times, else calculated and kept.
%   v = gbd.calc.shared.known(kind, key, make): make is a function without inputs that gives the
%   result, key a cell with all numbers and texts it depends on, kind names the calculation. The key is
%   compared bit by bit, so an answer is the one make would give. An error of make is passed on,
%   nothing is kept. Up to most results of a kind are kept, 5000 without that input, then they begin
%   anew, and all of them go when a library file changes (gbd.lib.state). Few results with large
%   inputs are the matter of gbd.calc.shared.remember.

if nargin < 4
    most = 5000;
end
persistent store at
now = gbd.lib.state();
if isempty(store) || now ~= at
    [store, at] = deal(struct(), now);
end
if ~isfield(store, kind) || store.(kind).Count >= most
    store.(kind) = containers.Map();
end
for k = 1:numel(key)
    x = key{k};
    if isnumeric(x) || islogical(x)
        x = [char([1, size(x)]), char(typecast(reshape(double(x), 1, []), 'uint16'))];
    else
        x = [char([2, strlength(x)]), char(x)];
    end
    key{k} = x;
end
key = [key{:}];
if isKey(store.(kind), key)
    v = store.(kind)(key);
    return
end
v = make();
if at == now                                % else a library file changed on the way
    of = store.(kind);
    of(key) = v; %#ok<NASGU>
end
end
