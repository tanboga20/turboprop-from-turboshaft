function tf = suits(kind, g)
%SUITS Whether the heat treatment of a grade can do what a kind of part needs.
%   tf = suits(kind, g), g a gbd.prod.grade:
%     gear      a carburized surface, the steel the strength of the design's gears is for
%     ring      a nitrided surface, the steel the strength of the design's ring is for
%     pin       a surface of at least 58 HRC, by any treatment: the rollers run on it
%     shaft, carrier   any steel that is not hard and brittle all through
%     housing   the cast aluminium alloy
%   58 HRC is the least hardness of a rolling bearing (NASA TN D-6632, 1972, introduction).

hard = g.core_HRC_lo >= 58;
switch kind
    case 'gear'
        tf = strcmp(g.heat_class, 'carburize');
    case 'ring'
        tf = strcmp(g.heat_class, 'nitride');
    case 'pin'
        tf = any(strcmp(g.heat_class, {'carburize', 'nitride'})) || strcmp(g.heat_class, 'through') && hard;
    case {'shaft', 'carrier'}
        tf = any(strcmp(g.heat_class, {'carburize', 'nitride'})) || strcmp(g.heat_class, 'through') && ~hard;
    case 'housing'
        tf = strcmp(g.heat_class, 't6');
    otherwise
        tf = strcmp(g.heat_class, 'through') && hard;
end
end
