function parts = castParts(H)
%CASTPARTS The parts of a housing as the CAD builds them.
%   parts = gbd.calc.housingfea.castParts(H), the parts gbd.cad.plan.housingParts builds: the
%   rear half, the plate between two stages where H has one, and the front half. H has
%   outline, L, nose_d, nose, back, joint, plate, wall, walls and seats as in
%   gbd.calc.housingfea.designHousing, whose housing is that of the CAD plan.
%   Always there are the two end walls and, where a nose leaves the outline, the wall at that
%   end of it. The seat of a ring gear has a wall of its own in the middle of its width. A
%   wall belongs to the part it lies in. Bearings side by side belong together, to the wall
%   they reach or that is nearest to them; only bearings on the propeller axis can stand in
%   the end wall of a nose. A hole belongs to the wall nearest to its middle.

wall = @(part, name, z) gbd.cad.plan.wall(part, name, z, zeros(0, 5));
D = H.nose_d + 2 * H.wall;
zones = [0, H.L, NaN];
if H.back > 0
    zones = [-H.back, 0, D; zones];
    walls = [wall('rear', 'nose', -H.back), wall('rear', 'rear', H.wall / 2)];
    walls(2).passes = [0 0 H.nose_d];
else
    walls = wall('rear', 'rear', 0);
end
joint = H.joint;
if H.plate > 0
    joint = H.joint + [0, H.plate];
    walls(end + 1) = wall('mid', 'stage', mean(joint));
end
for z = reshape(H.walls, 1, [])
    walls(end + 1) = wall(half(z), 'inner', z); %#ok<AGROW>
end
last = H.L;
if H.nose > 0
    last = H.L + H.nose;
    zones(end + 1, :) = [H.L, last, D];
    walls(end + 1) = wall('front', 'inner', H.L - H.wall / 2);
end
walls(end + 1) = wall('front', 'front', last);

relief = zeros(0, 5);
at = [walls.z];
nose = strcmp({walls.name}, 'nose') | strcmp({walls.name}, 'front') & H.nose > 0;
for s = reshape(H.seats, 1, [])
    mid = s.z0 + s.B / 2;
    span = [mid, mid];
    if any(strcmp(s.role, {'roller', 'qj'}))
        span = row(s);
    end
    switch s.role
        case 'ring'
            walls(end + 1) = gbd.cad.plan.wall(half(mid), 'ring', mid, [s.x, s.y, s.D, s.B, s.z0], [], true); %#ok<AGROW>
        case 'relief'
            relief(end + 1, :) = [s.x, s.y, s.D, s.z0, s.z0 + s.B]; %#ok<AGROW>
        otherwise
            d = max(max(span(1) - at, at - span(2)), 0) + 1e-6 * abs(at - mid);
            d(nose & hypot(s.x, s.y) > 1e-6) = Inf;
            [~, k] = min(d);
            if strcmp(s.role, 'pass')
                walls(k).passes(end + 1, :) = [s.x, s.y, s.D];
            else
                walls(k).seats(end + 1, :) = [s.x, s.y, s.D, s.B, s.z0];
            end
    end
end
parts = gbd.cad.plan.housingParts(struct('circles', H.outline, 'zones', zones, 'joint', joint, ...
    'walls', walls, 'relief', relief, 'wall', H.wall, 'ribs', {H.ribs}, 'bolt', H.bolt));

    function span = row(s)
        % From the first to the last face of the bearings that stand side by side with s.
        own = H.seats(ismember({H.seats.role}, {'roller', 'qj'}) & hypot([H.seats.x] - s.x, [H.seats.y] - s.y) < 1e-6);
        span = s.z0 + [0, s.B];
        for n = 1:numel(own)
            for o = own
                if o.z0 < span(2) + 1e-3 && o.z0 + o.B > span(1) - 1e-3
                    span = [min(span(1), o.z0), max(span(2), o.z0 + o.B)];
                end
            end
        end
    end

    function name = half(z)
        name = 'front';
        if z < H.joint
            name = 'rear';
        end
    end
end
