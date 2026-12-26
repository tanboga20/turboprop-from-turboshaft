function C = links(M)
%LINKS What holds the geometry of a drawing: its constraints and driving dimensions.
%   C = gbd.sketch.geom.links(M) is a 1xK struct array: type (of gbd.sketch.constrain, or
%   'dim_linear', 'dim_aligned', 'dim_radius', 'dim_diameter', 'dim_angle'), refs ([id n]
%   rows; places or pieces as the type asks), value (the target of a dimension [mm, deg]),
%   dir (of a linear one [deg]), way (the side of the corner an angle is measured on: the
%   directions of its legs, 2x2) and from (the id of the constraint or the dimension).

C = reshape(struct('type', {}, 'refs', {}, 'value', {}, 'dir', {}, 'way', {}, 'from', {}), 1, 0);
for c = M.constraints
    C(end + 1) = struct('type', c.type, 'refs', c.refs, 'value', NaN, 'dir', 0, 'way', [], 'from', c.id); %#ok<AGROW>
end
for e = M.entities(strcmp({M.entities.type}, 'dim'))
    if ~e.props.driving
        continue
    end
    g = e.geom;
    refs = g.ref;
    way = [];
    kind = e.props.kind;
    if any(strcmp(kind, {'radius', 'diameter'}))
        refs = refs(1, :);
    elseif strcmp(kind, 'angle')
        refs = refs(2:3, :);
        way = g.p(2:3, :) - g.p(1, :);
        [from, sweep] = gbd.sketch.geom.sector(e);
        if abs(mod(from - atan2d(way(1, 2), way(1, 1)) + 180, 360) - 180) > 1e-6 && sweep > 0
            refs = refs([2 1], :);                  % measured from the second leg
            way = way([2 1], :);
        end
    end
    if all(refs(:, 1))
        C(end + 1) = struct('type', ['dim_' kind], 'refs', refs, 'value', e.props.target, 'dir', g.dir, ...
            'way', way, 'from', e.id); %#ok<AGROW>
    end
end
end
