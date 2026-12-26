function k = ruleKind(part)
%RULEKIND The kind of a part as the rule files of the drawings name it.
%   k = gbd.cad.drw.ruleKind(part) is part.kind ('gear', 'ring', 'shaft', 'pin', 'carrier',
%   'housing', 'bearing'), but 'gear_shaft' for a gear in one piece with its shaft, that is one
%   without a bore of its own: its datum is the common axis A-B of its bearing seats, or its
%   spline when it floats, that of a gear with a bore the bore. 'flex_pin' for a flexible planet pin, which has one seat with a
%   fit of its own.

k = char(part.kind);
if strcmp(k, 'gear') && ~isempty(part.surfaces) && ~any(ismember({part.surfaces.type}, {'gear_bore', 'raceway'}))
    k = 'gear_shaft';
elseif strcmp(k, 'pin') && ~isempty(part.params) && any(strcmp({part.params.name}, 'd_core'))
    k = 'flex_pin';
end
end
