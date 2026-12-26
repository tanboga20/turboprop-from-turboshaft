function n = callsOf(act, name)
%CALLSOF How often a function of the app is called while act() runs.
%   n = callsOf(act, name): act is a function without inputs, name a function with its package
%   (gbd.goal.search). MATLAB's profiler counts the calls, so a result that is kept and not
%   calculated again is seen by its work: a test of seconds fails on a slow machine.
%
%   Shared helper of the tests (not a test itself).

file = which(name);
assert(~isempty(file), 'callsOf:name', 'no function %s', name);
stop = onCleanup(@() profile('off'));
profile('on');
act();
profile('off');
seen = profile('info').FunctionTable;
n = 0;
if ~isempty(seen)
    n = sum([0, seen(strcmp({seen.FileName}, file)).NumCalls]);
end
end
