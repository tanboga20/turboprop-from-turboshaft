function codes = selectable(axis_layout, prop_rotation)
%SELECTABLE Codes of the architectures that give the propeller axis and rotation asked for.
%   codes = gbd.arch.selectable(axis_layout, prop_rotation)
%
%   axis_layout is 'offset', 'coaxial' or 'any' (every axis), prop_rotation 'opposite',
%   'same' or 'any' (every rotation), as the inputs of gbd.params.definitions. codes
%   lists the architectures of gbd.arch.catalog whose axis and rotation match, in
%   catalog order (1xn cellstr); {} when none does.

C = gbd.arch.catalog();
axis_layout = char(axis_layout);
prop_rotation = char(prop_rotation);
match = (strcmp(axis_layout, 'any') | strcmp({C.axis}, axis_layout)) ...
    & (strcmp(prop_rotation, 'any') | strcmp({C.rotation}, prop_rotation));
codes = {C(match).code};
if isempty(codes)
    codes = {};
end
end
