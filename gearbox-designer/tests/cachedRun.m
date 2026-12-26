function res = cachedRun(reg, varargin)
%CACHEDRUN gbd.run of the shipped catalog, searched once per set of inputs in a MATLAB session.
%   res = cachedRun(reg)
%   res = cachedRun(reg, 'Progress', f)
%   returns what gbd.run gives for the registry reg. The first call with a set of inputs
%   (every value and its source) runs the search; a later call with the same set returns
%   the kept result, with the revision of the registry it is given, after calling f with
%   the arguments the search gave its progress function. An error f raises is not kept: it
%   leaves this function, where gbd.run would turn it into a message, so a test of such an
%   error runs gbd.run itself. With the option Choice nothing is searched, so gbd.run
%   builds that design anew each time and nothing is kept.
%
%   For tests of what the window or a page does with a result, as the window's RunFcn.
%   A test of the search itself runs gbd.run, as AppTest.testStudyFlow and
%   AppTest.testVisibleWindowRun do from the window. AppTest.testCachedRunEqualsTheRun
%   compares the two.
%
%   Shared helper of the tests (not a test itself).

persistent kept
if isempty(kept)
    kept = struct('inputs', {}, 'res', {}, 'calls', {});
end
f = @(varargin) [];
if any(strcmp(varargin(1:2:end), 'Choice'))
    res = gbd.run(reg, varargin{:});
    return
end
if ~isempty(varargin)
    assert(numel(varargin) == 2 && strcmp(varargin{1}, 'Progress'), 'cachedRun: only the options Progress and Choice');
    f = varargin{2};
end
values = reg.toStruct();
inputs = {values, cellfun(@(id) reg.source(id), fieldnames(values), 'UniformOutput', false)};
k = find(arrayfun(@(x) isequaln(x.inputs, inputs), kept), 1);
if isempty(k)
    calls = containers.Map('KeyType', 'double', 'ValueType', 'any');
    res = gbd.run(reg, 'Progress', @(varargin) note(calls, varargin));
    k = numel(kept) + 1;
    kept(k) = struct('inputs', {inputs}, 'res', res, 'calls', {listOf(calls)});
end
for c = kept(k).calls
    f(c{1}{:});
end
res = kept(k).res;
res.revision = reg.revision();
end

function note(calls, args)
% The arguments of one call of the progress function, noted in calls.
calls(calls.Count + 1) = args; %#ok<NASGU> a handle: the caller reads it
end

function v = listOf(calls)
% The noted calls in their order.
v = reshape(calls.values, 1, []);
end
