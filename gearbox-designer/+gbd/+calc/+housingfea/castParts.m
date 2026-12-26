function parts = castParts(H)
%CASTPARTS The parts of a housing as the CAD builds them.
%   parts = gbd.calc.housingfea.castParts(H), the parts gbd.cad.plan.housingParts builds: the
%   rear half, the plate between two stages where H has one, and the front half. H has
%   outline, L, nose_d, nose, back, joint, plate, thick, walls and seats as in
%   gbd.calc.housingfea.designHousing, whose housing is that of the CAD plan.
%   Always there are the two end walls and, where a nose leaves the outline, the wall at that
%   end of it. The seat of a ring gear has a wall of its own in the middle of its width. A
%   wall belongs to the part it lies in. Bearings side by side belong together, to the wall
%   they reach or that is nearest to them; only bearings on the propeller axis can stand in
%   the end wall of a nose, and those that reach it do. A hole belongs to the wall nearest to
%   its middle. A steel liner has one bore in the housing, over its bearings and the length
%   beside them (role 'liner').

wall = @(part, name, z) gbd.cad.plan.wall(part, name, z, zeros(0, 5));
t = H.thick;
D = H.nose_d + 2 * t.nose;
zones = [0, H.L, NaN];
if H.back > 0
    zones = [-H.back, 0, D; zones];
    walls = [wall('rear', 'nose', -H.back), wall('rear', 'rear', t.rear / 2)];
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
    walls(end + 1) = wall('front', 'inner', H.L - t.front / 2);
end
walls(end + 1) = wall('front', 'front', last);

relief = zeros(0, 5);
sleeve = {};                                         % the outer diameter of the sleeve of a ring gear
at = [walls.z];
HELD = {'roller', 'qj', 'liner'};
nose = strcmp({walls.name}, 'nose') | strcmp({walls.name}, 'front') & H.nose > 0;
for s = reshape(H.seats, 1, [])
    mid = s.z0 + s.B / 2;
    span = [mid, mid];
    if any(strcmp(s.role, HELD))
        span = row(s);
    end
    switch s.role
        case 'ring'
            walls(end + 1) = gbd.cad.plan.wall(half(mid), 'ring', mid, [s.x, s.y, s.D, s.B, s.z0], [], true); %#ok<AGROW>
            sleeve{numel(walls)} = sleeveAt(s); %#ok<AGROW>
        case 'relief'
            relief(end + 1, :) = [s.x, s.y, s.D, s.z0, s.z0 + s.B]; %#ok<AGROW>
        otherwise
            d = max(max(span(1) - at, at - span(2)), 0) + 1e-6 * abs(at - mid);
            if hypot(s.x, s.y) > 1e-6
                d(nose) = Inf;
            else
                d(nose & at > span(1) - 1e-6 & at < span(2) + 1e-6) = -1;
            end
            [~, k] = min(d);
            if strcmp(s.role, 'pass')
                walls(k).passes(end + 1, :) = [s.x, s.y, s.D];
            else
                walls(k).seats(end + 1, :) = [s.x, s.y, s.D, s.B, s.z0];
            end
    end
end
for s = reshape(H.seats(strcmp({H.seats.role}, 'liner')), 1, [])
    for k = 1:numel(walls)
        walls(k).seats = whole(walls(k).seats, [s.x, s.y, s.D, s.B, s.z0]);
    end
end
[walls.boss_d] = deal([]);
for k = find(~cellfun(@isempty, sleeve))
    walls(k).boss_d = sleeve{k};
end
parts = gbd.cad.plan.housingParts(struct('circles', H.outline, 'zones', zones, 'joint', joint, ...
    'walls', walls, 'relief', relief, 'wall', t.shell, 'thick', t, 'ribs', {H.ribs}, 'bolt', H.bolt));

    function span = row(s)
        % From the first to the last face of the bearings that stand side by side with s.
        own = H.seats(ismember({H.seats.role}, HELD) & hypot([H.seats.x] - s.x, [H.seats.y] - s.y) < 1e-6);
        span = s.z0 + [0, s.B];
        for n = 1:numel(own)
            for o = own
                if o.z0 < span(2) + 1e-3 && o.z0 + o.B > span(1) - 1e-3
                    span = [min(span(1), o.z0), max(span(2), o.z0 + o.B)];
                end
            end
        end
    end

    function d = sleeveAt(s)
        % That of the seat s, joined to the shell where it comes near to it.
        own = hypot(H.outline(:, 1) - s.x, H.outline(:, 2) - s.y) < 1e-6;
        d = gbd.cad.plan.sleeveOf(s.D + 2 * t.shell, max([Inf(~any(own)); H.outline(own, 3)]) - 2 * t.shell, t.shell);
    end

    function name = half(z)
        name = 'front';
        if z < H.joint
            name = 'rear';
        end
    end
end

function rows = whole(rows, liner)
% The seats [x y D B z0] of a wall, with those that meet the row liner in the same bore joined to it.
at = find(all(abs(rows - liner) < 1e-9, 2), 1);
if isempty(at)
    return
end
span = [liner(5), liner(5) + liner(4)];
on = false(size(rows, 1), 1);
for n = 1:size(rows, 1)
    on = all(abs(rows(:, 1:3) - liner(1:3)) < 1e-6, 2) & rows(:, 5) < span(2) + 1e-3 & rows(:, 5) + rows(:, 4) > span(1) - 1e-3;
    span = [min(rows(on, 5)), max(rows(on, 5) + rows(on, 4))];
end
rows(at, 4:5) = [diff(span), span(1)];
on(at) = false;
rows(on, :) = [];
end
