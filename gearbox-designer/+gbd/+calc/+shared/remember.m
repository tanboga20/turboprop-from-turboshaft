function varargout = remember(kind, key, make, most)
%REMEMBER A result that was calculated before for the same inputs, else calculated and kept.
%   [a, b, ...] = gbd.calc.shared.remember(kind, key, make): make is a function without inputs that
%   gives the results, key holds everything they depend on, kind names the calculation. The last
%   eight results of a kind are kept until MATLAB closes, or the last `most` of them
%   (remember(kind, key, make, most)): few of a kind whose results are large. An error of make is
%   passed on, nothing is kept. A kind is always asked for the same number of results. All results
%   go when a library file changes (gbd.lib.state). Small results that are asked for thousands of
%   times are the matter of gbd.calc.shared.known.
%
%   Where the key holds the inputs of a run as gbd.calc.shared.Reads, only those that were read until the
%   result was there have to be the same, the first time and now. So what make gets must come from the
%   key or from that object, and it must be made from the object after its log began. Nobody says which inputs
%   these are: the object writes them down. A result that holds such an object itself is not kept.
%
%   T = gbd.calc.shared.remember() is what was asked for since the start or the last such call, for the
%   tests: a struct array with kind, known and made (how often it was found and calculated), seconds (of the
%   calculations, with those inside them) and read (cellstr, what they read of the inputs).

persistent store at told
if isempty(told)
    told = struct();
end
if nargin == 0
    x = reshape(struct2cell(told), 1, []);
    varargout = {[struct('kind', {}, 'known', {}, 'made', {}, 'seconds', {}, 'read', {}), x{:}]};
    told = struct();
    return
end
if nargin < 4
    most = 8;
end
now = gbd.lib.state();
if isempty(store) || now ~= at
    [store, at] = deal(struct(), now);
end
if ~isfield(store, kind)
    store.(kind) = cell(0, 4);
end
if ~isfield(told, kind)
    told.(kind) = struct('kind', kind, 'known', 0, 'made', 0, 'seconds', 0, 'read', {{}});
end
[key, inputs] = gbd.calc.shared.Reads.outOf(key);
S = store.(kind);
for k = 1:size(S, 1)
    if isequaln(S{k, 1}, key) && sameRead(S(k, 3:4), inputs)
        varargout = S{k, 2};
        store.(kind) = S([k, 1:k - 1, k + 1:end], :);
        for x = inputs                      % whoever asks has now read what the result was made from
            noteAll(x{1}, S{k, 3});
        end
        told.(kind).known = told.(kind).known + 1;
        return
    end
end
v = cell(1, max(nargout, 1));
start = tic;
[v{:}] = make();
varargout = v;
[told.(kind).made, told.(kind).seconds] = deal(told.(kind).made + 1, told.(kind).seconds + toc(start));
[read, values] = deal(cell(1, 0));
if ~isempty(inputs)
    for x = inputs
        read = unique([read, readNames(x{1})]);
    end
    values = cellfun(@(x) valuesOf(x, read), inputs, 'UniformOutput', false);
    told.(kind).read = unique([told.(kind).read, read]);
    if gbd.calc.shared.Reads.isIn(v)
        told.(kind).read = unique([told.(kind).read, {'not kept'}]);
        return
    end
end
if at == now                                % else a library file changed on the way
    S = store.(kind);                       % make may have kept something of its own kind
    store.(kind) = [{key, v, read, values}; S(1:min(end, most - 1), :)];
end
end

function tf = sameRead(was, inputs)
% Whether the inputs of today have the values of was, {names, values} of a kept result.
tf = numel(was{2}) == numel(inputs);
for k = 1:numel(inputs)
    tf = tf && isequaln(valuesOf(inputs{k}, was{1}), was{2}{k});
end
end
