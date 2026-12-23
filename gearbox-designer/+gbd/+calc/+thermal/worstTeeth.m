function q = worstTeeth(pairs)
%WORSTTEETH The pair of teeth that decides whether a gearbox scuffs.
%   q = gbd.calc.thermal.worstTeeth(pairs) for the rows scuff of the temperature page (its private
%   function analyse): a pair that fails, then one that is not certain, then one that cannot be
%   judged, then the hottest.
%   q = gbd.calc.thermal.worstTeeth(in) for the inputs in of the page calculates that pair without
%   the cold start and the clearances, in a fraction of the time of gbd.calc.thermal.compute. It
%   is [] when an input is missing or the design has no pair of teeth.

if ~isfield(pairs, 'state')
    M = gbd.calc.thermal.readTables(pairs);
    q = [];
    if ~isempty(intersect({M.faults.field}, {'nodes', 'links', 'oilways', 'pairs', 'bearings', 'shafts'}))
        return
    end
    try
        A = analyse(M, pairs, true);
    catch err
        if ~any(strcmp(err.identifier, {'gbd:therm:floating', 'gbd:therm:flow'}))
            rethrow(err);
        end
        return
    end
    if ~isempty(A.scuff)
        q = gbd.calc.thermal.worstTeeth(A.scuff);
    end
    return
end
rank = struct('finding', 1, 'unsure', 2, 'not_evaluated', 3, 'pass', 4);
r = cellfun(@(s) rank.(s), {pairs.state});
[~, order] = sortrows([r(:), -[pairs.hi].']);
q = pairs(order(1));
end
