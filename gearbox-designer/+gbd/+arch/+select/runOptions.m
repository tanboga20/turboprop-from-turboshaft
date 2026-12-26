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
%     weigh      'Weigh', false by default: true ends the search with the drawn parts of its
%                lightest designs (gbd.arch.select.weigh); a chosen design is weighed alone
%     pace       'Pace', [] by default: a function f(n) called before each design is weighed, n the
%                designs weighed so far. An error it raises ends the run
%     wide       'Wide', [] by default: the designs of a search over every face width
%                (gbd.goal.everyWidth), which the run then describes instead of searching
%                with the one width ratio of its inputs
%     proof      'Proof', [] by default: a struct that lets the weighing look for a lighter design
%                among all designs of the architecture and say whether one is left
%                (gbd.arch.select.prove): key, the inputs of the search, by which the answer is kept;
%                below [kg], the lightest design of the architectures before this one, Inf without one;
%                work, how much work this may take; worth, the share by which a design has to be lighter
%                to be looked for, 0 for the complete proof
%     keep       'Keep', [] by default: the result R of this architecture in an earlier run, whose search
%                over every width stays as it is. The run builds the design 'Choice' of that search again
%                with its inputs, which gbd.size.settle has changed (gbd.arch.select.found)
%   Every architecture run takes them; those that do not prune (M0, M1, M4) do not read
%   the first two.

p = inputParser;
p.FunctionName = fn;
p.addParameter('Prune', true, @(x) isscalar(x) && (islogical(x) || isnumeric(x)));
p.addParameter('MassBand', 0, @(x) isnumeric(x) && isscalar(x) && x >= 0);
p.addParameter('Choice', [], @(x) isempty(x) || isstruct(x) && isscalar(x));
p.addParameter('Weigh', false, @(x) isscalar(x) && islogical(x));
p.addParameter('Pace', [], @(x) isempty(x) || isa(x, 'function_handle') && isscalar(x));
p.addParameter('Wide', [], @(x) isempty(x) || isstruct(x) && isscalar(x));
p.addParameter('Proof', [], @(x) isempty(x) || isstruct(x) && isscalar(x));
p.addParameter('Keep', [], @(x) isempty(x) || isstruct(x) && isscalar(x));
p.parse(varargin{:});
o = struct('prune', logical(p.Results.Prune), 'mass_band', p.Results.MassBand, 'choice', p.Results.Choice, ...
    'weigh', p.Results.Weigh, 'pace', p.Results.Pace, 'wide', p.Results.Wide, ...
    'proof', p.Results.Proof, 'keep', p.Results.Keep);
end
