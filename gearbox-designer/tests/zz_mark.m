function out = zz_mark(what, limit)
% what MATLAB does now; a watchdog ends the process when it does the same for limit seconds
persistent M w
if nargin == 0, out = M; return, end
if isempty(M), M = struct('what', '', 't', tic, 'limit', 120, 'told', 0); end
M.what = what; M.t = tic; M.told = 0; if nargin > 1, M.limit = limit; end
if isempty(w) || ~isvalid(w), w = timer('Name', 'zz', 'Period', 5, 'ExecutionMode', 'fixedSpacing', 'TimerFcn', @(varargin) zz_watch()); start(w); end
end
