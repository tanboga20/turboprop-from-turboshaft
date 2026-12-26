function [f, msg] = checked(e)
%CHECKED An entity of a drawing after a change, checked again (gbd.sketch.entity); its id
%   and layer stay. f is e and msg says why when the change makes no entity.

[f, msg] = gbd.sketch.entity(e.type, e.geom, e.props, e.layer);
if isempty(msg)
    f.id = e.id;
else
    f = e;
end
end
