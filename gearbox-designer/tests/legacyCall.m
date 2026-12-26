function varargout = legacyCall(name, varargin)
%LEGACYCALL A function of legacy/rgb_sizing, called with that folder in front of the path.
%   [y, ...] = legacyCall(name, x, ...) is [y, ...] = name(x, ...). The folder holds
%   functions with the names of those in sizing/, so it is on the path during the call only:
%   the path before it comes back, also when the call fails. needLegacy first.
%
%   Shared helper of the tests (not a test itself).

old = addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'legacy', 'rgb_sizing'));
back = onCleanup(@() path(old));
[varargout{1:nargout}] = feval(name, varargin{:});
end
