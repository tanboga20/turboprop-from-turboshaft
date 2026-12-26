function tf = suits(kind, g)
%SUITS Whether the heat treatment of a grade can do what a kind of part needs.
%   tf = suits(kind, g), g a gbd.prod.grade:
%     gear      a carburized surface, the steel the strength of the design's gears is for
%     ring      a nitrided or a carburized surface
%     pin       a surface of at least 58 HRC, by any treatment: the rollers run on it
%     shaft     any steel that is not hard and brittle all through, or titanium
%     carrier   such a steel without a hardened surface, for which the app has no route, or titanium
%     liner, spacer   as a shaft, but no titanium
%     housing   a light casting alloy that is aged (T5, T6 or T7)
%   58 HRC is the least hardness of a rolling bearing (NASA TN D-6632, 1972, introduction).

hard = g.core_HRC_lo >= 58;
if strcmp(kind, 'sleeve')                   % the transfer sleeve of the oil, as a spacer
    kind = 'spacer';
end
switch kind
    case 'gear'
        tf = strcmp(g.heat_class, 'carburize');
    case 'ring'
        tf = any(strcmp(g.heat_class, {'nitride', 'carburize'}));
    case 'pin'
        tf = any(strcmp(g.heat_class, {'carburize', 'nitride'})) || strcmp(g.heat_class, 'through') && hard;
    case 'carrier'
        tf = strcmp(g.heat_class, 'through') && ~hard || strcmp(gbd.mat.grade(g.id).family, 'titanium');
    case {'shaft', 'liner', 'spacer', 'retainer'}
        tf = any(strcmp(g.heat_class, {'carburize', 'nitride'})) || strcmp(g.heat_class, 'through') && ~hard ...
            || strcmp(kind, 'shaft') && strcmp(gbd.mat.grade(g.id).family, 'titanium');
    case 'housing'
        tf = any(strcmp(g.heat_class, {'t5', 't6', 't7'}));
    otherwise
        tf = strcmp(g.heat_class, 'through') && hard;
end
end
