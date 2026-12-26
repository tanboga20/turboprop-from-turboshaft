function p = plays(in, only)
%PLAYS The clearances and temperatures of the bearings alone, without the rest of the page.
%   p = gbd.calc.thermal.plays(in) for the inputs in of the temperature page is the field play of
%   gbd.calc.thermal.compute(in), in a fraction of its time: no teeth, no gear pairs, no random
%   coefficients, no texts and drawings. It is [] when an input is missing.
%   p = gbd.calc.thermal.plays(in, 'hot') has only k and hot of each bearing, sooner still.

p = [];
if nargin < 2
    only = 'play';
end
M = gbd.calc.thermal.readTables(in);
if ~isempty(intersect({M.faults.field}, {'nodes', 'links', 'oilways', 'pairs', 'bearings', 'shafts'}))
    return
end
try
    A = analyse(M, in, only);
catch err
    if ~any(strcmp(err.identifier, {'gbd:therm:floating', 'gbd:therm:flow'}))
        rethrow(err);
    end
    return
end
if strcmp(only, 'hot')
    p = struct('k', num2cell(1:numel(M.bearings)), 'hot', []);
    for k = 1:numel(p)
        p(k).hot = hotOf(M, A, k);
    end
    return
end
p = playOf(M, A, in);
end
