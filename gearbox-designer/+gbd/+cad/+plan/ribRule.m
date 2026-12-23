function R = ribRule(zones)
%RIBRULE How many gussets a nose of the housing has, how thick and how long they are.
%   R = gbd.cad.plan.ribRule(zones): zones the rows [z0 z1 D] of gbd.cad.plan.housingParts. R is
%   what its field ribs takes: n = rule('rib_n'), t = rule('rib_t_ratio') times the wall of the
%   housing, and L, the share rule('rib_L_ratio') of the longest nose [mm]; [] without a nose. The
%   three numbers come from the finite element analysis of the housings (gbd.calc.housingfea).

R = [];
nose = zones(~isnan(zones(:, 3)), :);
if ~isempty(nose) && gbd.cad.rule('rib_n') > 0
    R = struct('n', gbd.cad.rule('rib_n'), 't', gbd.cad.rule('rib_t_ratio') * gbd.cad.rule('housing_wall'), ...
        'L', gbd.cad.rule('rib_L_ratio') * max(nose(:, 2) - nose(:, 1)));
end
end
