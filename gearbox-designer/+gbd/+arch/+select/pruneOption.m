function prune = pruneOption(fn, varargin)
%PRUNEOPTION The option 'Prune' of an architecture run whose search prunes: true unless asked otherwise.
%   prune = gbd.arch.select.pruneOption(fn, ...)
%
%   Reads the name-value pair 'Prune' (logical or numeric scalar, true by default) of the
%   run fn ('gbd.arch.m2.run'), the name its errors give: false makes the search evaluate
%   every candidate (gbd.arch.select.prunedSearch), which the tests compare with the
%   search that prunes. gbd.arch.m2.run and gbd.arch.m3.run read it with it.

p = inputParser;
p.FunctionName = fn;
p.addParameter('Prune', true, @(x) isscalar(x) && (islogical(x) || isnumeric(x)));
p.parse(varargin{:});
prune = logical(p.Results.Prune);
end
