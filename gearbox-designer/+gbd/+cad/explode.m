function P = explode(P, gap)
%EXPLODE The places of the exploded view of a part plan.
%   P = gbd.cad.explode(P)
%   P = gbd.cad.explode(P, gap)
%
%   P is a part plan with a layout (gbd.cad.partPlan). instances.explode [dx dy dz] of every
%   part is filled with the way from the place in the assembly to that in the exploded view
%   [mm]; nothing else is changed. gap [mm] is the room between two neighbours,
%   rule('explode_gap_ratio') times the length of the housing when left out.
%
%   Every part moves along the propeller axis. The instances of a part that stand at the same
%   height keep together, so both rollers of a shaft are two groups. The groups are taken in
%   the order of the middles of their lengths, the rear housing half first and the front one
%   last; at the same height the sun comes first, then ring, planets, rollers and pins, as
%   they come off the carrier. The middle one stays where it is. Each of the others goes on
%   as far as it has to in order to clear all those between it and the middle by the gap,
%   seen from the front as rectangles; two shafts side by side may keep the same height.
%   Planets, pins and rollers also go half a gap outwards from their own centre. The parts of an
%   accessory gearbox come apart beyond those of the reducer (gbd.cad.agb.explode). The parts
%   of the oil system (group 5) stay where they are in the assembly.

RANK = {'sun', 'ring', 'planet', 'planet_rollers', 'planet_pin'};
walls = P.layout.walls;
if nargin < 2 || isempty(gap)
    gap = gbd.cad.rule('explode_gap_ratio') * walls(strcmp({walls.name}, 'front')).z;
end

box_ = [P.parts.group] == 6;               % the accessory gearbox comes apart on its own
rest = ~box_ & [P.parts.group] ~= 5;       % a bent tube has no box, and it follows no axis
own = P.parts(box_);
parts = P.parts(rest);
G = struct('part', {}, 'at', {}, 'z', {}, 'box', {}, 'key', {});
for k = 1:numel(parts)
    p = parts(k);
    t = vertcat(p.instances.t);
    out = zeros(size(t));
    if any(strcmp(regexprep(p.id, '\d$', ''), RANK(3:5)))
        r = vecnorm(t(:, 1:2), 2, 2);
        out(:, 1:2) = t(:, 1:2) ./ r * gap / 2;
    end
    b = gbd.cad.partBox(p);
    if ~strcmp(p.kind, 'housing')          % turned by its phase: the circle around it
        r = max(abs(b([1 2 4 5])));
        b([1 2 4 5]) = [-r -r r r];
    end
    [~, ~, level] = uniquetol(t(:, 3), 1e-6, 'DataScale', 1);
    for n = 1:max(level)
        at = reshape(find(level == n), 1, []);
        g = struct('part', k, 'at', at, 'z', t(at(1), 3) + b([3 6]), ...
            'box', t(at, [1 2 1 2]) + out(at, [1 2 1 2]) + b([1 2 4 5]), 'key', [0 0]);
        order = find(strcmp(regexprep(p.id, '\d$', ''), RANK));
        if isempty(order)
            order = 0;
        end
        g.key = [round(mean(g.z), 3), order];
        if strcmp(p.id, 'housing_rear')
            g.key(1) = -Inf;
        elseif strcmp(p.id, 'housing_front')
            g.key(1) = Inf;
        end
        G(end + 1) = g; %#ok<AGROW>
    end
    for j = 1:size(t, 1)
        parts(k).instances(j).explode = out(j, :);
    end
end
[~, order] = sortrows(vertcat(G.key));
G = G(order);

mid = ceil(numel(G) / 2);
dz = zeros(1, numel(G));
for k = mid + 1:numel(G)
    for j = mid:k - 1
        if meet(G(k).box, G(j).box)
            dz(k) = max(dz(k), G(j).z(2) + dz(j) + gap - G(k).z(1));
        end
    end
end
for k = mid - 1:-1:1
    for j = k + 1:mid
        if meet(G(k).box, G(j).box)
            dz(k) = min(dz(k), G(j).z(1) + dz(j) - gap - G(k).z(2));
        end
    end
end
for k = 1:numel(G)
    for j = G(k).at
        parts(G(k).part).instances(j).explode(3) = dz(k);
    end
end
if any(strcmp({own.id}, 'agb_base'))
    own = gbd.cad.agb.explode(own, parts, gap);
end
P.parts(rest) = parts;
P.parts(box_) = own;
end

function tf = meet(a, b)
% Whether a rectangle [x0 y0 x1 y1] of the rows of a lies over one of b.
tf = any(a(:, 1) < b(:, 3).' & b(:, 1).' < a(:, 3) & a(:, 2) < b(:, 4).' & b(:, 2).' < a(:, 4), 'all');
end
