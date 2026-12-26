function h = postRoom(V, od)
%POSTROOM How far before a wall the axis of a tube lies when a clamp can hold it there [mm].
%   h = postRoom(V, od): V of private/bodies, od the outer diameter of the tube. The clamp's loop
%   and under it a post as high as the hole of its screw is deep, so that the wall stays whole.
%   For a tube without a clamp in the table only the gap to a standing part.

c = clampFor(od);
h = od / 2 + gbd.cad.oil.size('tube_gap');
if ~isempty(c)
    h = max(h, od / 2 + gbd.cad.oil.size('clamp_cushion') + c.band + V.clamp_screw.depth + 0.5);
end
end
