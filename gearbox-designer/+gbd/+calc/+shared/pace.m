function pace(k, n)
%PACE Where a long calculation is, for the window that shows its progress and can stop it.
%   gbd.calc.shared.pace(k, n) says that step k of n of a long calculation begins. The finite
%   element calculators call it before each mesh. Nothing happens unless a watcher is set.
%
%   gbd.calc.shared.pace(watcher) sets the function watcher(k, n) that is told; when it returns
%   true, the calculation ends with the error gbd:stopped. gbd.calc.shared.pace([]) ends the
%   watch.

persistent watcher
if nargin == 1
    watcher = k;
elseif ~isempty(watcher) && isequal(watcher(k, n), true)
    error('gbd:stopped', 'The calculation was stopped.');
end
end
