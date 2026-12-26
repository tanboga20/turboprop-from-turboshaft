function [tf, push] = heldByBox(res)
%HELDBYBOX Whether the distance from the bearing to the propeller of a design came from its box.
%   [tf, push] = gbd.agb.heldByBox(res) is true when the input overhang_mm of the result res of
%   gbd.run has the source gbd.agb.fromBox. push is the moment of the box on the propeller shaft
%   that this source names [N·m, for fatigue and at limit load].

[tf, push] = deal(false, [0 0]);
if isfield(res, 'sources') && isfield(res.sources, 'overhang_mm')
    b = gbd.agb.readFromBox(char(res.sources.overhang_mm));
    [tf, push] = deal(b.is, b.push);
end
end
