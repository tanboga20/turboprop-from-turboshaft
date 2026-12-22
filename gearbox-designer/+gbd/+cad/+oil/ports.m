function [R, F] = ports(V, lube, dir)
%PORTS Where the oil leaves the housing, where it flows through its walls, and the breather.
%   [R, F] = gbd.cad.oil.ports(V, lube, dir): V the room of the parts (private/bodies), lube the oil (gbd.cad.oil.supply), dir [x y] the direction in which the
%   weight pulls. Lengths in mm in the frame of the assembly. Fields of R:
%     sump       gbd.cad.oil.down of the inside of the housing, out: that of its outside
%     ports      struct array id, kind ('scavenge', 'chip', 'drain', 'breather'), at [x y z]
%                on the outside, dir (outwards), d_mm the bore, in (the housing half)
%     equipment  struct array id, kind, D, L, at, dir: chip detectors, drain plug, breather
%     windows    struct array wall, z0, z1, outline (a path), h (height), area_mm2, need_mm2
%                and in: the openings at the foot of the inner walls
%     bars       rows [x1 y1 z1 x2 y2 z2 R] of what stands out of the housing
%   F holds the findings.
%
%   The housing is as deep at every place along its axis, but for a smaller nose, so the sump
%   is its whole bottom line. With the nose up or down the oil runs to one end of it. That is why there is a
%   scavenge outlet at each end, with a chip detector beside it, along the bottom line or,
%   in a short sump, a little up the side. Every inner wall has a
%   window at its foot, else it would dam the oil. The drain plug lies between the front
%   outlet and the wall behind it, the breather at the highest line above it.
%   Window: as high as the bosses of the wall leave room, at most window_h, and as wide as
%   the whole flow of the jets asks for, at most window_half to either side. The oil may rise
%   to running_clearance below the lowest turning part; under this head H an opening passes
%   Q = window_Cd A sqrt(2 g H) (Torricelli). The finding window_small tells where it stays
%   too narrow.

size_ = @(id) gbd.cad.oil.size(id);
c = gbd.cad.rule('running_clearance');
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
sump = gbd.cad.oil.down(V.cavity, dir);
out = gbd.cad.oil.down(V.shell, dir);
w = V.w;
inner = V.walls(~ismember({V.walls.name}, {'rear', 'front'}));
[~, k] = sort([inner.z0]);
inner = inner(k);

% ---- the windows
turning = V.turning(V.turning(:, 3) < V.L & V.turning(:, 4) > V.z0, :);
lowest = max(turning(:, 1:2) * sump.dir.' + turning(:, 5));
head = sump.low * sump.dir.' - lowest - c;
flow = lube.Q_jets / 6e4;
if isnan(flow)
    flow = 0;
end
windows = struct('wall', {}, 'z0', {}, 'z1', {}, 'outline', {}, 'h', {}, 'area_mm2', {}, 'need_mm2', {}, 'in', {});
for q = inner
    bosses = V.rings(V.rings(:, 3) < q.z1 & V.rings(:, 4) > q.z0, [1 2 5]);
    for s = V.seats
        if s.z0 < q.z1 && s.z1 > q.z0
            bosses(end + 1, :) = [s.xy, s.D / 2 + w]; %#ok<AGROW>
        end
    end
    foot = sump;                                           % of the stretch the wall stands in
    k = find([V.zones.z0] < (q.z0 + q.z1) / 2 & [V.zones.z1] > (q.z0 + q.z1) / 2, 1);
    if ~isempty(k)
        foot = gbd.cad.oil.down(V.zones(k).cavity, dir);
    end
    room = min([Inf; foot.low * foot.dir.' - bosses(:, 1:2) * foot.dir.' - bosses(:, 3)]);
    h = min(size_('window_h'), room);
    need = flow / (size_('window_Cd') * sqrt(2 * 9.81 * max(head, 0) * 1e-3)) * 1e6;
    label = 'other';
    if any(strcmp(q.name, {'stage', 'ring', 'inner'}))
        label = q.name;
    end
    name = gbd.calc.shared.say(['cadoil_wall_' label]);
    if h < 2 || head <= 0
        F(end + 1) = gbd.cad.oil.finding('window_none', name, q.z0, max(room, 0)); %#ok<AGROW>
        continue
    end
    [outline, area] = window(foot, h, need, deg2rad(size_('window_half')));
    windows(end + 1) = struct('wall', q.name, 'z0', q.z0, 'z1', q.z1, 'outline', outline, 'h', h, ...
        'area_mm2', area, 'need_mm2', need, 'in', q.host); %#ok<AGROW>
    if area < need * (1 - 1e-9)
        F(end + 1) = gbd.cad.oil.finding('window_small', name, q.z0, area, need); %#ok<AGROW>
    end
end

% ---- along the bottom line
d = lube.in.dr_mm;
chip = gbd.cad.oil.envelope('chip');
drain = gbd.cad.oil.envelope('drain');
air = gbd.cad.oil.envelope('breather');
list = struct('id', {'scavenge_rear', 'chip_rear', 'scavenge_front', 'chip_front', 'drain'}, ...
    'kind', {'scavenge', 'chip', 'scavenge', 'chip', 'drain'}, 'd', {d, chip.D / 2, d, chip.D / 2, size_('drain_d')}, ...
    'r', {d / 2 + w, chip.D / 2 + 2, d / 2 + w, chip.D / 2 + 2, drain.D / 2 + 2}, 'front', {false, false, true, true, true});
rear = V.span + [w, -w];
front = rear;
inner = inner([inner.z1] > V.span(1) & [inner.z0] < V.span(2));
if ~isempty(inner)
    rear(2) = inner(1).z0;
    front(1) = inner(end).z1;
end
used = zeros(0, 2);
R = struct('sump', sump, 'out', out, 'ports', struct('id', {}, 'kind', {}, 'at', {}, 'dir', {}, 'd_mm', {}, 'in', {}), ...
    'equipment', struct('id', {}, 'kind', {}, 'D', {}, 'L', {}, 'at', {}, 'dir', {}), 'windows', windows, 'bars', zeros(0, 7));
flange = V.flangeZ;
for q = list
    span = rear;
    if q.front
        span = front;
    end
    z = placed(span + [1 -1] * (q.r + 1), q.r, [used; flange], q.front);
    [at, n] = deal(out.low, out.dir);
    if isnan(z) && strcmp(q.kind, 'chip')
        % no room along the axis: beside its outlet, a little up the side
        mate = R.ports(strcmp({R.ports.id}, strrep(q.id, 'chip', 'scavenge')));
        if ~isempty(mate)
            z = mate.at(3);
            s = pathHit(V.shell, out.low - out.dir, out.dir);
            [at, n] = pathAt(V.shell, s + d / 2 + w + q.r + 2);
        end
    end
    if isnan(z)
        F(end + 1) = gbd.cad.oil.finding('no_room_port', gbd.calc.shared.say(['cadoil_port_' q.id])); %#ok<AGROW>
        continue
    end
    used(end + 1, :) = z + [-1 1] * q.r; %#ok<AGROW>
    host = V.parts(hostAt(V, z)).id;
    R.ports(end + 1) = struct('id', q.id, 'kind', q.kind, 'at', [at, z], 'dir', [n, 0], 'd_mm', q.d, 'in', host);
    long = size_('entry_boss');
    if strcmp(q.kind, 'chip')
        R.equipment(end + 1) = struct('id', q.id, 'kind', 'chip', 'D', chip.D, 'L', chip.L, 'at', [at, z], 'dir', [n, 0]);
        long = chip.L;
    elseif strcmp(q.kind, 'drain')
        R.equipment(end + 1) = struct('id', q.id, 'kind', 'drain', 'D', drain.D, 'L', drain.L, 'at', [out.low, z], 'dir', [out.dir, 0]);
        long = drain.L;
    end
    R.bars(end + 1, :) = [at, z, at + long * n, z, q.r];
end

% ---- the breather, over the front part
z = placed(front + [1 -1] * (air.D / 2 + 1), air.D / 2, flange, false, mean(front));
if isnan(z)
    F(end + 1) = gbd.cad.oil.finding('no_room_port', gbd.calc.shared.say('cadoil_port_breather'));
else
    host = V.parts(hostAt(V, z)).id;
    R.ports(end + 1) = struct('id', 'breather', 'kind', 'breather', 'at', [out.high, z], 'dir', [-out.dir, 0], ...
        'd_mm', size_('breather_d'), 'in', host);
    R.equipment(end + 1) = struct('id', 'breather', 'kind', 'breather', 'D', air.D, 'L', air.L, 'at', [out.high, z], 'dir', [-out.dir, 0]);
    R.bars(end + 1, :) = [out.high, z, out.high - air.L * out.dir, z, air.D / 2];
end
end

function z = placed(span, r, taken, fromFront, wish)
% The first free place from one end of span for a boss of the radius r, NaN without room.
z = NaN;
at = span(1):1:span(2);
if isempty(at)
    return
end
if nargin > 4
    [~, k] = sort(abs(at - wish));
    at = at(k);
elseif fromFront
    at = span(2):-1:span(1);
end
for x = at
    if all(x + r + 1 <= taken(:, 1) | x - r - 1 >= taken(:, 2))
        z = x;
        return
    end
end
end

function [seg, A] = window(sump, h, need, half)
% The opening at the lowest point: between two arcs at a round bottom, a rectangle at a flat
% one. A is its area.
if isfinite(sump.R)
    [R, r] = deal(sump.R, sump.R - h);
    ring = (R^2 - r^2) / 2;                                % area per radian
    b = min(half, max(need / ring / 2, h / R));
    A = 2 * b * ring;
    c = sump.low - R * sump.dir;
    a0 = atan2(sump.dir(2), sump.dir(1));
    p = @(q, a) c + q * [cos(a0 + a), sin(a0 + a)];
    seg = [arc([p(R, -b); p(R, b)], c, true), line([p(R, b); p(r, b)]), arc([p(r, b); p(r, -b)], c, false), ...
        line([p(r, -b); p(R, -b)])];
else
    b = min(0.4 * 2 * sump.flat, max(need / h / 2, h / 2));
    A = 2 * b * h;
    t = [-sump.dir(2), sump.dir(1)];
    q = [sump.low - b * t; sump.low + b * t; sump.low + b * t - h * sump.dir; sump.low - b * t - h * sump.dir];
    for k = 4:-1:1
        seg(k) = line([q(k, :); q(mod(k, 4) + 1, :)]);
    end
end
end

function s = line(p)
s = struct('type', 'line', 'p', p, 'c', [], 'ccw', false);
end

function s = arc(p, c, ccw)
s = struct('type', 'arc', 'p', p, 'c', c, 'ccw', ccw);
end
