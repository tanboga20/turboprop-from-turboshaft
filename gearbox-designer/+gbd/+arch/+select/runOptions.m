function o = runOptions(fn, varargin)
%RUNOPTIONS The name-value options of an architecture run.
%   o = gbd.arch.select.runOptions(fn, ...)
%
%   fn is the name of the run ('gbd.arch.m2.run'), which its errors give. o has the fields
%     prune      'Prune', true by default: false makes a search that prunes evaluate every
%                candidate (gbd.arch.select.prunedSearch), which the tests compare with the
%                search that prunes
%     mass_band  'MassBand', 0 by default: the share by which a design may be heavier than
%                the lightest one and is still kept by a search that prunes (0.1: every
%                design within 10 % of the lightest is among the designs of the result)
%     choice     'Choice', [] by default: a chosen design (gbd.arch.readChoice) the run
%                builds and describes instead of searching
%   Every architecture run takes them; those that do not prune (M0, M1, M4) read the
%   choice only.

p = inputParser;
p.FunctionName = fn;
p.addParameter('Prune', true, @(x) isscalar(x) && (islogical(x) || isnumeric(x)));
p.addParameter('MassBand', 0, @(x) isnumeric(x) && isscalar(x) && x >= 0);
p.addParameter('Choice', [], @(x) isempty(x) || isstruct(x) && isscalar(x));
p.parse(varargin{:});
o = struct('prune', logical(p.Results.Prune), 'mass_band', p.Results.MassBand, 'choice', p.Results.Choice);
end
