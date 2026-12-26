function c = allowedChoices(axis_layout, prop_rotation)
%ALLOWEDCHOICES The choices of the architecture input that the axis and rotation allow.
%   c = gbd.arch.allowedChoices(axis_layout, prop_rotation)
%
%   c is {'auto', <codes>} with the codes of gbd.arch.selectable(axis_layout,
%   prop_rotation) when some architecture is selectable, and {} when none is: then no
%   choice of architecture, not even auto, gives a design. The choice rule of the
%   architecture input in gbd.params.definitions allows these.

codes = gbd.arch.selectable(axis_layout, prop_rotation);
if isempty(codes)
    c = {};
else
    c = [{'auto'}, codes];
end
end
