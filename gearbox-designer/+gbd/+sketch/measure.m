function v = measure(e)
%MEASURE What a dimension measures: mm, for the kind 'angle' degrees.
%   v = gbd.sketch.measure(e), e an entity of the type 'dim' (gbd.sketch.entity): the
%   distance of its two points along its direction ('linear') or straight ('aligned'), the
%   radius or the diameter, or the angle between its legs, 0 to 360, on the side where its
%   line stands (geom.at).

p = e.geom.p;
switch e.props.kind
    case 'linear'
        v = abs((p(2, :) - p(1, :)) * [cosd(e.geom.dir); sind(e.geom.dir)]);
    case 'angle'
        [~, v] = gbd.sketch.geom.sector(e);
    otherwise
        v = norm(p(2, :) - p(1, :)) * (1 + strcmp(e.props.kind, 'diameter'));
end
end
