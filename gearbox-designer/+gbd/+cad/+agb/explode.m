function parts = explode(parts, others, gap)
%EXPLODE The places of the accessory gearbox in the exploded view.
%   parts = gbd.cad.agb.explode(parts, others, gap): parts of the group 6, others the parts of the
%   reducer with their explode filled, gap the room between two neighbours [mm]. instances.explode
%   [dx dy dz] is filled.
%
%   The box comes apart along its shafts, away from the reducer: the quill to the reducer, the
%   base, the bearings on its side, the shafts with their gears and spacers, the other bearings,
%   the cover, then behind it the seals, the quills and the units. What faces the reducer beside
%   the box goes the other way in the same order. Each group clears the one before by the gap.

z = zeros(0, 2);
for p = reshape(others, 1, [])
    b = gbd.cad.partBox(p);
    for q = reshape(p.instances, 1, [])
        z(end + 1, :) = q.t(3) + q.explode(3) + b([3 6]); %#ok<AGROW>
    end
end
base = parts(strcmp({parts.id}, 'agb_base'));
joint = base.surfaces(strcmp({base.surfaces.type}, 'joint_face')).z0;
wall = base.features(strcmp({base.features.name}, 'Shell')).args;
dir = 1;                                    % away from the reducer
if abs(wall.z0 - joint) < 1e-6
    dir = -1;
end
near = mean([wall.z0, wall.z1]);            % the middle of the base: what lies before it is near
N = zeros(0, 6);                            % part, instance, rank, first and last z, place
for k = 1:numel(parts)
    p = parts(k);
    b = gbd.cad.partBox(p);
    for j = 1:numel(p.instances)
        at = p.instances(j).t(3) + b([3 6]);
        far = dir * (mean(at) - near) > 0;
        N(end + 1, :) = [k, j, rankOf(p, far), at, 0]; %#ok<AGROW>
    end
end
edge = max(z(:, 2));
if dir < 0
    edge = min(z(:, 1));
end
for rank = unique(N(:, 3)).'                % from the reducer outwards
    on = N(:, 3) == rank;
    first = min(dir * N(on, 4:5), [], 'all');
    move = max(dir * edge + gap - first, 0);
    N(on, 6) = dir * move;
    edge = dir * (max(dir * N(on, 4:5), [], 'all') + move);
end
for q = N.'
    parts(q(1)).instances(q(2)).explode = [0 0 q(6)];
end
end

function r = rankOf(p, far)
% The order of the parts from the reducer outwards.
if strcmp(p.id, 'agb_quill')
    r = 4;
elseif strcmp(p.id, 'agb_base')
    r = 5;
elseif strcmp(p.id, 'agb_cover')
    r = 9;
elseif startsWith(p.id, 'brg_')
    r = 6 + 2 * far;
elseif startsWith(p.id, 'agb_seal_')
    r = 10 * far + 3 * ~far;
elseif startsWith(p.id, 'agb_quill_')
    r = 11 * far + 2 * ~far;
elseif startsWith(p.id, 'agb_unit_')
    r = 12 * far + 1 * ~far;
else
    r = 7;
end
end
