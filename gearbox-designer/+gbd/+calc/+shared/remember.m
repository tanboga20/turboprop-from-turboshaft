function varargout = remember(kind, key, make, most)
%REMEMBER A result that was calculated before for the same inputs, else calculated and kept.
%   [a, b, ...] = gbd.calc.shared.remember(kind, key, make): make is a function without inputs that
%   gives the results, key holds everything they depend on, kind names the calculation. The last
%   eight results of a kind are kept until MATLAB closes, or the last `most` of them
%   (remember(kind, key, make, most)): few of a kind whose results are large. An error of make is
%   passed on, nothing is kept. A kind is always asked for the same number of results. All results
%   go when a library file changes (gbd.lib.state). Small results that are asked for thousands of
%   times are the matter of gbd.calc.shared.known.

if nargin < 4
    most = 8;
end
persistent store at
now = gbd.lib.state();
if isempty(store) || now ~= at
    [store, at] = deal(struct(), now);
end
if ~isfield(store, kind)
    store.(kind) = cell(0, 2);
end
S = store.(kind);
for k = 1:size(S, 1)
    if isequaln(S{k, 1}, key)
        varargout = S{k, 2};
        store.(kind) = S([k, 1:k - 1, k + 1:end], :);
        return
    end
end
v = cell(1, max(nargout, 1));
[v{:}] = make();
varargout = v;
if at == now                                % else a library file changed on the way
    S = store.(kind);                       % make may have kept something of its own kind
    store.(kind) = [{key, v}; S(1:min(end, most - 1), :)];
end
end
