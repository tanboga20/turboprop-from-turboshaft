function rest = closesAfter(seconds, windows)
%CLOSESAFTER Windows that MATLAB waits for too long are closed.
%   rest = closesAfter(seconds, windows) deletes the figures that windows() gives when rest is
%   not cleared within so many seconds. MATLAB waits for the answer of a window without a
%   limit (exportapp) or for ten minutes (drawnow), and a page that hangs never gives one;
%   the end of the window ends the wait. Only a waiting MATLAB does this: a calculation goes
%   on to its end first.

watch = timer('StartDelay', seconds, 'TimerFcn', @(~, ~) delete(windows()));
rest = onCleanup(@() ended(watch));
start(watch);
end

function ended(watch)
stop(watch);
delete(watch);
end
