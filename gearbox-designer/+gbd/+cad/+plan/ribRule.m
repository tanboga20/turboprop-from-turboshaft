function R = ribRule(zones, in)
%RIBRULE How many gussets a nose of the housing has, how thick and how long they are.
%   R = gbd.cad.plan.ribRule(zones, in): zones the rows [z0 z1 D] of gbd.cad.plan.housingParts, in the
%   inputs of the run with the choices of the plan (gbd.cad.plan.places). R is what the field
%   ribs of housingParts takes: n, t and L [mm]; [] without a nose or without gussets. It is
%   in.cad.ribs where that is given; else n = rule('rib_n'), t = rule('rib_t_ratio') times the wall
%   behind the front nose, and L, the share rule('rib_L_ratio') of the longest nose. A given L or t that is empty
%   follows the rule. The three numbers come from the finite element analysis of the housings
%   (gbd.calc.housingfea).

R = [];
[~, ~, wall] = gbd.cad.plan.wallOf(in);
nose = zones(~isnan(zones(:, 3)), :);
if isempty(nose)
    return
end
own = struct('n', gbd.cad.rule('rib_n'), 't', gbd.cad.rule('rib_t_ratio') * wall.front, ...
    'L', gbd.cad.rule('rib_L_ratio') * max(nose(:, 2) - nose(:, 1)));
if isfield(in, 'cad') && isstruct(in.cad.ribs)
    for f = {'n', 't', 'L'}
        if isfield(in.cad.ribs, f{1}) && ~isempty(in.cad.ribs.(f{1}))
            own.(f{1}) = in.cad.ribs.(f{1});
        end
    end
end
if own.n > 0
    R = own;
end
end
