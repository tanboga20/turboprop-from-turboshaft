function [R, F] = ports(V, lube, dir, falls)
%PORTS Where the oil leaves the housing, where it flows through its walls, and the breather.
%   [R, F] = gbd.cad.oil.ports(V, lube, dir, falls): V the room of the parts (private/bodies),
%   lube the oil (gbd.cad.oil.supply), dir [x y] the direction in which the weight pulls, falls
%   rows [z flow], where the oil of each jet falls and its flow [L/min]. Lengths in mm in the
%   frame of the assembly. Fields of R:
%     sump       gbd.cad.oil.down of the inside of the housing, out: that of its outside
%     ports      struct array id, kind ('scavenge', 'chip', 'drain', 'breather'), at [x y z]
%                on the outside, dir (outwards), d_mm the bore, in (the housing half)
%     equipment  struct array id, kind, D, L, at, dir: chip detectors, drain plug, breather
%     windows    struct array wall, z0, z1, outline (a path), h (height), area_mm2, need_mm2
%                and in: the openings at the foot of the inner walls
%     drains     struct array from, to [x y z], d_mm, in and plug: the drillings under the
%                bearing that closes a nose
%     bars       rows [x1 y1 z1 x2 y2 z2 R] of what stands out of the housing
%     short      how much too high the oil stands under what turns [mm], where a wall lets too little
%                of it through; Inf where a part of the sump has no outlet, 0 where all of it runs off
%   F holds the findings.
%
%   The housing is as deep at every place along its axis, but for a smaller nose, so the sump
%   is its whole bottom line. With the nose up or down the oil runs to one end of it. That is why there is a
%   scavenge outlet at each end, with a chip detector beside it, along the bottom line or,
%   in a short sump, a little up the side. Every inner wall has a
%   window at its foot, else it would dam the oil. The drain plug lies between the front
%   outlet and the wall behind it, the breather at the highest line above it. What finds no
%   room in the compartment at its end of the sump goes into the next one. Where the drain plug
%   finds none along the whole bottom line, it stands beside the front outlet, a little up the
%   side the chip detector does not take. Some millimetres of oil then stay in the housing.
%   A nose is a sump of its own, higher than the main one. Where the plate behind it has only a
%   hole for the shaft it gets a window at the foot of the nose. Where a bearing seat fills it
%   from side to side, a drilling runs under the seat back into the main sump; a second one
%   from outside opens it into the nose and is plugged.
%   A ring gear whose sleeve fills the housing down to the bottom leaves no room for a window. The
%   sump then ends at both faces of that sleeve, not at the wall that carries it.
%   Window: as high as the bosses of the wall leave room, at most window_h, and as wide as
%   the flow of the jets on one side of the wall asks for, the larger of the two, at most
%   window_half to either side. The oil may rise to running_clearance below the lowest turning
%   part, H above the bottom. An opening then passes window_Cd times the integral of
%   sqrt(2 g (H - y)) over its area, y the height above the bottom (Torricelli); what lies
%   higher than the oil passes nothing. Where a window is narrower, or has no room at all beside
%   the sleeve of a ring gear, the sump falls into parts. Each part then has its own scavenge
%   outlet, scavenge_mid for one between two such walls. The oil runs to the low end of its part
%   when the nose goes up or down by pitch degrees: one outlet stands in the middle of the part,
%   or two at its ends where the oil would rise into the gears before it gets there. Where the
%   oil still rises too high, or a part has no outlet, window_small or window_none tells it.
%   A long nose has an outlet at its far end too (scavenge_nose), for the same reason.

size_ = @(id) gbd.cad.oil.size(id);
c = gbd.cad.rule('running_clearance');
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
sump = gbd.cad.oil.down(V.cavity, dir);
out = gbd.cad.oil.down(V.shell, dir);
[w, metal] = deal(V.w, V.metal);
inner = V.walls(~[V.walls.outer]);
[~, k] = sort([inner.z0]);
inner = inner(k);
[noses, drains, far, f] = nosesOf(V, dir);
F = [F, f];

% ---- the windows
turning = V.turning(V.turning(:, 3) < V.L & V.turning(:, 4) > V.z0, :);
% how high the oil may stand under each of them, rows [z0 z1 mm], and under all of them
room_ = [turning(:, 3:4), sump.low * sump.dir.' - turning(:, 1:2) * sump.dir.' - turning(:, 5) - c];
head = min(room_(:, 3));
windows = struct('wall', {}, 'z0', {}, 'z1', {}, 'outline', {}, 'h', {}, 'area_mm2', {}, 'need_mm2', {}, 'in', {});
weak = struct('z', {}, 'z0', {}, 'z1', {}, 'finding', {});
for q = [inner, V.walls(noses)]
    % with the nose up the oil from ahead of the wall has to go through, with the nose down that
    % from behind it; the jets in the wall itself count on both sides
    flow = max(sum(falls(falls(:, 1) > q.z0, 2)), sum(falls(falls(:, 1) < q.z1, 2))) / 6e4;
    round_ = [V.rings; V.holds];                           % ring gears, and what holds the liners
    bosses = round_(round_(:, 3) < q.z1 & round_(:, 4) > q.z0, [1 2 5]);
    for s = V.bores
        if s.z0 < q.z1 && s.z1 > q.z0
            bosses(end + 1, :) = [s.xy, s.D / 2 + w]; %#ok<AGROW>
        end
    end
    foot = sump;                                           % of the stretch the wall stands in
    if q.outer                                             % the nose behind it
        foot = gbd.cad.oil.down(V.zones(behind(V, q)).cavity, dir);
        bosses(end + 1, :) = [0 0, q.open]; %#ok<AGROW>
    end
    room = min([Inf; foot.low * foot.dir.' - bosses(:, 1:2) * foot.dir.' - bosses(:, 3)]);
    h = min(size_('window_h'), room);
    label = 'other';
    if any(strcmp(q.name, {'stage', 'ring', 'inner'}))
        label = q.name;
    end
    name = gbd.calc.shared.say(['cadoil_wall_' label]);
    if h < 2 || head <= 0
        z = [q.z0, q.z1];
        for s = V.rings.'                                  % a sleeve that fills the housing to the bottom ends it earlier
            if s(3) < q.z1 && s(4) > q.z0 && sump.low * sump.dir.' - s(1:2).' * sump.dir.' - s(5) < 2
                z = [min(z(1), s(3)), max(z(2), s(4))];
            end
        end
        weak(end + 1) = struct('z', q.z0, 'z0', z(1), 'z1', z(2), 'finding', ...
            gbd.cad.oil.finding('window_none', name, q.z0, max(room, 0), size_('sump_growth'))); %#ok<AGROW>
        continue
    end
    [outline, area, passes] = window(foot, h, head, flow / size_('window_Cd'), deg2rad(size_('window_half')));
    need = area * flow / size_('window_Cd') / passes;      % at the mean speed in this opening
    windows(end + 1) = struct('wall', q.name, 'z0', q.z0, 'z1', q.z1, 'outline', outline, 'h', h, ...
        'area_mm2', area, 'need_mm2', need, 'in', q.host); %#ok<AGROW>
    if area < need * (1 - 1e-9)
        weak(end + 1) = struct('z', q.z0, 'z0', q.z0, 'z1', q.z1, 'finding', ...
            gbd.cad.oil.finding('window_small', name, q.z0, area, need, size_('sump_growth'))); %#ok<AGROW>
    end
end

% ---- along the bottom line
d = lube.in.dr_mm;
chip = gbd.cad.oil.envelope('chip');
drain = gbd.cad.oil.envelope('drain');
air = gbd.cad.oil.envelope('breather');
list = struct('id', {'scavenge_rear', 'chip_rear', 'scavenge_front', 'chip_front', 'drain'}, ...
    'kind', {'scavenge', 'chip', 'scavenge', 'chip', 'drain'}, 'd', {d, chip.D / 2, d, chip.D / 2, size_('drain_d')}, ...
    'r', {d / 2 + metal, chip.D / 2 + 2, d / 2 + metal, chip.D / 2 + 2, drain.D / 2 + 2}, 'front', {false, false, true, true, true});
inner = inner([inner.z1] > V.span(1) & [inner.z0] < V.span(2));
ends = V.walls([V.walls.outer]);                           % the walls at both ends of the wide part
floor_ = reshape([[inner.z0]; [inner.z1]], 2, []).';        % where the floor of the sump ends at each wall
for q = weak
    floor_([inner.z0] == q.z, :) = repmat([q.z0, q.z1], nnz([inner.z0] == q.z), 1);
end
rooms = [[max([V.span(1) + w, ends([ends.z0] < mean(V.span)).z1]); floor_(:, 2)], ...
    [floor_(:, 1); min([V.span(2) - w, ends([ends.z1] > mean(V.span)).z0])]];              % the compartments of the sump
[list.rooms] = deal(1:size(rooms, 1));
[list.wish] = deal(NaN);
[list.under] = deal(false);
part = 1 + cumsum([0, ismember([inner.z0], [weak.z])]);   % compartments joined by windows are one
slope = tand(size_('pitch'));
% no port stands at the joint, nor does one open against the sleeve of a ring gear: a gap of a
% quarter of its bore lets the oil in as fast as the bore itself. The outlets, from which the
% pump draws the oil, do with a sixth
sleeves = @(low, dir, gap) V.rings(low * dir.' - V.rings(:, 1:2) * dir.' - V.rings(:, 5) < gap, 3:4);
flange = V.flangeZ;
bolts = boltsAt(V, out.low, out.dir);
five = list;
parts = part(end);
edges = zeros(parts, 2);
for m = 1:parts
    own = find(part == m);
    edges(m, :) = [rooms(own(1), 1), rooms(own(end), 2)];
end
reaches = @(z, edge) tooHigh(z, edge, room_, slope) == 0;
two = arrayfun(@(m) ~reaches(mean(edges(m, :)), edges(m, :)), 1:parts).';        % the parts that need an outlet at both ends
least = Inf;
% a single outlet stands in the middle of its part, or beside it where something else has no room
% at last it moves to one end with its boss under the wall there
for share = [0.5 0.35 0.65 0.2 0.8 0 1]
    [l, z] = laid(five, rooms, edges, part, share, two, flange, bolts, V.span, ...
        @(kind) sleeves(sump.low, out.dir, d / (4 + 2 * strcmp(kind, 'scavenge'))), reaches);
    missing = nnz(isnan(z)) + numel(z) * nnz(isnan(z) & strcmp({l.kind}, 'scavenge'));
    if missing < least
        [list, zs, least] = deal(l, z, missing);
    end
    if least == 0
        break
    end
end
R = struct('sump', sump, 'out', out, 'ports', struct('id', {}, 'kind', {}, 'at', {}, 'dir', {}, 'd_mm', {}, 'in', {}), ...
    'equipment', struct('id', {}, 'kind', {}, 'D', {}, 'L', {}, 'at', {}, 'dir', {}), 'windows', windows, ...
    'drains', drains, 'bars', zeros(0, 7), 'short', 0);
k = find(~isnan(zs));
used = [repmat(out.low, numel(k), 1), zs(k).', [list(k).r].'];         % [x y z r] of the bosses
for i = 1:numel(list)
    [q, z] = deal(list(i), zs(i));
    [at, n] = deal(out.low, out.dir);
    if isnan(z) && ~strcmp(q.kind, 'scavenge')
        % no room along the axis: beside its outlet, a little up the side, the drain plug on the other one
        plug = strcmp(q.kind, 'drain');
        mate = R.ports(strcmp({R.ports.id}, strrep(strrep(q.id, 'chip', 'scavenge'), 'drain', 'scavenge_front')));
        if isempty(mate) && plug
            mate = R.ports(strcmp({R.ports.kind}, 'scavenge'));
        end
        if ~isempty(mate)
            [at, n, z] = beside(V, out, q, mate(end).at(3), rooms, (1 - 2 * plug) * (d / 2 + metal + q.r + 2), used);
        end
    end
    if isnan(z) && (endsWith(q.id, '_2') || startsWith(q.id, 'scavenge_mid'))
        continue                                           % the window beside it tells it below
    elseif isnan(z)
        F(end + 1) = gbd.cad.oil.finding('no_room_port', gbd.calc.shared.say(['cadoil_port_' q.id])); %#ok<AGROW>
        continue
    end
    used(end + 1, :) = [at, z, q.r];
    host = V.parts(hostAt(V, z)).id;
    R.ports(end + 1) = struct('id', q.id, 'kind', q.kind, 'at', [at, z], 'dir', [n, 0], 'd_mm', q.d, 'in', host);
    long = size_('entry_boss');
    if strcmp(q.kind, 'chip')
        R.equipment(end + 1) = struct('id', q.id, 'kind', 'chip', 'D', chip.D, 'L', chip.L, 'at', [at, z], 'dir', [n, 0]);
        long = chip.L;
    elseif strcmp(q.kind, 'drain')
        R.equipment(end + 1) = struct('id', q.id, 'kind', 'drain', 'D', drain.D, 'L', drain.L, 'at', [at, z], 'dir', [n, 0]);
        long = drain.L;
    end
    R.bars(end + 1, :) = [at, z, at + long * n, z, q.r];
end

% ---- the parts of the sump that no window joins: each needs an outlet
at = [-Inf, sort([weak.z]), Inf];
out_ = R.ports(strcmp({R.ports.kind}, 'scavenge'));
out_ = arrayfun(@(q) q.at(3), out_);
dry = arrayfun(@(k) ~any(out_ > at(k) & out_ < at(k + 1)), 1:numel(at) - 1);
[~, order] = sort([weak.z]);
ends = [V.span(1) + w, weak(order).z1; weak(order).z0, V.span(2) - w];       % the first and the last place of each
over = zeros(size(dry));                                   % how much too high the oil stands at one end
for k = 1:numel(dry) * ~isempty(weak)
    z = out_(out_ > at(k) & out_ < at(k + 1));
    if ~isempty(z)
        over(k) = tooHigh(z, ends(:, k).', room_, slope);
    end
end
over(dry & ~isempty(weak)) = Inf;
R.short = max(over);
for q = weak
    k = find(at == q.z, 1);
    if any(over([k - 1, k]) > 0)
        F(end + 1) = q.finding; %#ok<AGROW>
    end
end

% ---- the outlets at the far ends of the noses
for q = far
    R.ports(end + 1) = q; %#ok<AGROW>
    R.bars(end + 1, :) = [q.at, q.at + size_('entry_boss') * q.dir, q.d_mm / 2 + metal];
end

% ---- the breather, over the front part
z = NaN;
r = air.D / 2 + 2;                                         % with the flat round its face, as under the other bought parts
for k = size(rooms, 1):-1:1
    if isnan(z)
        z = placed(rooms(k, :) + [1 -1] * (r + 1), r, [V.flangeZ; sleeves(sump.high, -out.dir, d / 4); ...
            beforeBolts(boltsAt(V, out.high, -out.dir), r, zeros(0, 1), zeros(0, 1))], false, mean(rooms(k, :)));
    end
end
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

function [window, drains, ports, F] = nosesOf(V, dir)
% How the oil leaves each nose: window lists the walls that need an opening at the foot of the
% nose, drains the drillings under the seats that fill one, ports the outlets at the far end of
% such a nose, where the oil would stand higher than nose_pool when that end is the low one.
window = zeros(1, 0);
drains = struct('from', {}, 'to', {}, 'd_mm', {}, 'in', {}, 'plug', {});
ports = struct('id', {}, 'kind', {}, 'at', {}, 'dir', {}, 'd_mm', {}, 'in', {});
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
d = gbd.cad.oil.size('nose_drain_d');
gap = gbd.cad.oil.size('tube_gap');
[w, metal] = deal(V.w, V.metal);
dir = dir / norm(dir);
for k = find([V.walls.outer])
    q = V.walls(k);
    [i, ahead] = behind(V, q);
    face = q.z0;                                           % the side of the wall in the main room
    if ahead < 0
        face = q.z1;
    end
    if isempty(i)
        continue                                           % an end wall
    end
    nose = gbd.cad.oil.down(V.zones(i).cavity, dir);
    R = nose.low * dir.';
    in = V.bores(arrayfun(@(b) norm(b.xy) < 1e-6, V.bores));
    % the wall, and what joins it as wide as the nose: the step that holds the liner of a seat ahead of it
    full = [q.z0, q.z1];
    for s = V.holds(hypot(V.holds(:, 1), V.holds(:, 2)) < 1e-6 & V.holds(:, 5) >= R - 2, 3:4).'
        if s(1) <= full(2) + 1e-6 && s(2) >= full(1) - 1e-6
            full = [min(full(1), s(1)), max(full(2), s(2))];
        end
    end
    shut = in(arrayfun(@(b) b.z0 <= full(2) + 1e-6 && b.z1 >= full(1) - 1e-6 && b.D / 2 + w >= R - 2, in));
    far = V.L;                                             % how far the nose is free behind that seat
    if ahead < 0
        far = V.z0;
    end
    if isempty(shut)
        if q.open < R - 1
            window(end + 1) = k; %#ok<AGROW>
        end
        continue
    end
    edge = max(ahead * [shut.z0, shut.z1]);
    rest = in(arrayfun(@(b) min(ahead * [b.z0, b.z1]) > edge + 1e-6, in));
    if ~isempty(rest)
        far = ahead * min(ahead * [[rest.z0], [rest.z1]]);
    end
    if ahead * far - edge < d + 4
        continue                                           % the seat fills the nose, no room is closed off
    end
    % under the seat, clear of the sleeve that may stand before it (private/transfer)
    r = max([shut.D]) / 2 + w + 2 * gbd.cad.oil.size('drill_min') + 9.5 + d / 2;
    z = ahead * edge + ahead * (d / 2 + 2);
    e = between(@(e) plateGap([(R - 1) * e, z], [(r + d / 2 + metal) * e, z], d / 2 + metal, V.plates) >= gap ...
        && plateGap([r * e, face], [r * e, z], d / 2 + metal, V.plates) >= 0, dir);
    [~, rim] = pathHit(V.cavity, [0 0], e);
    main = rim * e.';
    if r + d / 2 + 1 > main
        F(end + 1) = gbd.cad.oil.finding('no_room_drain', r + d / 2 + 1, main); %#ok<AGROW>
        continue
    end
    host = V.parts(hostAt(V, z)).id;
    drains(end + 1) = struct('from', [r * e, face], 'to', [r * e, z], 'd_mm', d, 'in', host, 'plug', false); %#ok<AGROW>
    drains(end + 1) = struct('from', [(r + d / 2 + metal) * e, z], 'to', [(R - 1) * e, z], 'd_mm', d, 'in', host, 'plug', true); %#ok<AGROW>
    z2 = far - ahead * (d / 2 + metal + 2);
    if abs(z2 - z) * tand(gbd.cad.oil.size('pitch')) > gbd.cad.oil.size('nose_pool')
        Ro = R + w;                                        % the outside of the nose
        e = between(@(e) plateGap([(R - 1) * e, z2], [(Ro + 200) * e, z2], d / 2 + metal, V.plates) >= gap, dir);
        names = {'scavenge_nose_rear', 'scavenge_nose'};
        ports(end + 1) = struct('id', names{1 + (ahead > 0)}, 'kind', 'scavenge', 'at', [Ro * e, z2], 'dir', [e, 0], ...
            'd_mm', d, 'in', V.parts(hostAt(V, z2)).id); %#ok<AGROW>
    end
end
end

function [i, ahead] = behind(V, q)
% The zone of the nose behind an end wall q of the wide part, [] without one, and whether it
% lies ahead of the wall (1) or behind it (-1).
ahead = 2 * (q.z1 > mean(V.span)) - 1;
if ahead > 0
    i = find(abs([V.zones.z0] - V.span(2)) < 1e-6 & q.z0 < V.span(2), 1);
else
    i = find(abs([V.zones.z1] - V.span(1)) < 1e-6 & q.z1 > V.span(1), 1);
end
end

function e = between(free, dir)
% The direction next to dir that is free: at the foot of the nose or, where a rib stands
% there, beside it.
for turn = [0, reshape([1; -1] * (2.5:2.5:45), 1, [])]
    e = dir * [cosd(turn), sind(turn); -sind(turn), cosd(turn)];
    if free(e)
        return
    end
end
end

function mm = tooHigh(z, edge, room, slope)
% How much too high [mm] the oil of a part of the sump between the ends edge stands under what turns
% before it gets to the nearest of the outlets z, with the nose up or down by the angle of this slope;
% 0 where it stands low enough. The oil runs to one end and stands level with the outlet nearest to
% it. room: rows [z0 z1 mm], how high it may stand under each turning body.
z0 = max(room(:, 1), edge(1));
z1 = min(room(:, 2), edge(2));
high = max(min(z) - z0, z1 - max(z)) * slope - room(:, 3);
mm = max([0; high(z1 > z0)]);
end

function [list, zs] = laid(five, rooms, edges, part, share, two, flange, bolts, span, shutOf, reaches)
% The outlets, the chip detectors and the drain, and where each stands along the bottom line, NaN
% without room. edges: the ends of each part of the sump, part: the part of each compartment. A
% single outlet stands at the given share of its part, for 0 and 1 with its boss under the wall
% there where that has room; two tells which parts need one at both ends.
% shutOf(kind) gives the stretches where a sleeve is in the way, reaches(z, edge) whether the oil of
% a part gets to its outlets with the nose up or down before it touches what turns.
parts = size(edges, 1);
for pass = 1:2
    list = five;
    of = zeros(1, numel(list));                            % the part of each outlet
    for m = 1:parts * (parts > 1)
        q = five(1 + 2 * (m == parts));                    % the first and the last part have theirs
        q.rooms = find(part == m);
        if ~two(m)
            q.wish = edges(m, 1) + share * diff(edges(m, :));
            q.under = share == 0 || share == 1;
        end
        i = 1 + 2 * (m == parts);
        if m > 1 && m < parts                              % one between two such walls gets its own
            q.id = 'scavenge_mid';
            if m > 2
                q.id = sprintf('scavenge_mid%d', m - 1);
            end
            i = numel(list) + 1;
        end
        list(i) = q;
        of(i) = m;
        if two(m)
            q.id = [q.id '_2'];
            q.front = ~q.front;
            list(end + 1) = q; %#ok<AGROW>
            of(end + 1) = m; %#ok<AGROW>
        end
    end
    for i = 1:numel(list)
        list(i).shut = shutOf(list(i).kind);
    end
    zs = along(list, rooms, flange, bolts, span);
    if isnan(zs(5))                                        % the drain comes before the chip detectors
        order = [1 3 5 2 4, 6:numel(list)];
        z = along(list(order), rooms, flange, bolts, span);
        if ~isnan(z(3))
            [list, zs, of] = deal(list(order), z, of(order));
        end
    end
    late = find(strcmp({list.kind}, 'scavenge'));
    if any(isnan(zs(late)))                                % the outlets come before everything else
        order = [late, find(strcmp({list.kind}, 'drain')), find(strcmp({list.kind}, 'chip'))];
        z = along(list(order), rooms, flange, bolts, span);
        if nnz(isnan(z(1:numel(late)))) < nnz(isnan(zs(late)))
            [list, zs, of] = deal(list(order), z, of(order));
        end
    end
    % one outlet that gave way to a flange may leave the oil too high at the far end of its part
    late = false(parts, 1);
    for m = find(~two).'
        z = zs(of == m);
        late(m) = isscalar(z) && ~isnan(z) && ~reaches(z, edges(m, :));
    end
    if ~any(late)
        break
    end
    two = two | late;
end
end

function zs = along(list, rooms, flange, bolts, span)
% Where the ports stand along the bottom line, one after the other, NaN without room, clear of the
% bolts beside the line (boltsAt). A chip detector stays in the compartment of its outlet. Where a
% compartment is too short for a whole boss, only its hole has to open into it: the boss stands on
% the outside, under the wall beside it, but not beyond the end faces of the housing, span.
zs = nan(1, numel(list));
used = flange;
for i = 1:numel(list)
    q = list(i);
    q.shut = [q.shut; zeros(0, 2)];
    done = find(~isnan(zs));
    taken = [used; beforeBolts(bolts, q.r, zs(done).', [list(done).r].')];
    order = q.rooms;
    if q.front
        order = flip(order);
    end
    if ~isnan(q.wish)
        [~, by] = sort(max(max(rooms(order, 1) - q.wish, q.wish - rooms(order, 2)), 0));
        order = order(by);
    end
    if strcmp(q.kind, 'chip')
        order = order(1);
    end
    for beside = unique([q.under, false, true], 'stable')
        for k = order
            if isnan(zs(i))
                [room, shut] = deal(rooms(k, :) + [1 -1] * (q.r + 1), q.shut);
                if beside
                    room = rooms(k, :) + [1 -1] * (q.d / 2 + 1);
                    shut = shut + [1 -1] * (q.r - q.d / 2);
                    room = [max(room(1), span(1) + q.r), min(room(2), span(2) - q.r)];
                end
                if isnan(q.wish)
                    zs(i) = placed(room, q.r, [taken; shut], q.front);
                else
                    zs(i) = placed(room, q.r, [taken; shut], q.front, q.wish);
                end
            end
        end
    end
    if ~isnan(zs(i))
        used(end + 1, :) = zs(i) + [-1 1] * q.r; %#ok<AGROW>
    end
end
end

function B = boltsAt(V, at, dir)
% The bolts of the joint between the halves beside a line that leaves the housing at the point at [x y]
% in the direction dir: V.tools with d, how far the room of the tools at each bolt is from the line.
B = V.tools;
if isempty(B)
    return
end
v = B.xy - at;
along_ = min(max(v * dir.', 0), 60);                       % the boss with its fitting
B.d = hypot(v(:, 1) - along_ * dir(1), v(:, 2) - along_ * dir(2)) - [B.seat, B.R];
end

function S = beforeBolts(B, r, z, R)
% The stretch [z0 z1] along the housing in which a boss of the radius r would stand before a bolt of B
% (boltsAt), without a row where it reaches none. Washer, head and nut keep their seat and a socket fits
% one end of each bolt (private/boltRoom); z and R are the places and the radii of the bosses that stand already.
S = zeros(0, 2);
if isempty(B)
    return
end
short = r - sqrt(max(r^2 - max(B.d, 0).^2, 0));            % a round boss is narrower beside its middle
for i = find(B.d(:, 1) < r).'
    S(end + 1, :) = B.z + [-1 1] .* (B.near - short(i, 1)); %#ok<AGROW>
end
for i = find(B.d(:, 2) < r).'
    mine = R > B.d(i, 2);
    ahead = any(mine & z - R < B.z(1) & z + R > B.z(1) - B.far(1));
    behind_ = any(mine & z + R > B.z(2) & z - R < B.z(2) + B.far(2));
    if ahead ~= behind_
        S(end + 1, :) = B.z + [-1 1] .* (B.far - short(i, 2)) .* [behind_, ahead]; %#ok<AGROW>
    end
end
end

function [at, n, z] = beside(V, out, q, z0, rooms, first, used)
% The place of a port q that finds no room along the bottom line: beside its outlet at the height z0, the
% length first round the housing from the bottom line, on the side of its sign. Where a bolt of the flange
% is in the way, it moves along the axis inside the compartment of the outlet, else the least that is needed
% farther up the side. used: rows [x y z r] of the other bosses. z is NaN without room.
s = pathHit(V.shell, out.low - out.dir, out.dir);
[~, k] = min(max(max(rooms(:, 1) - z0, z0 - rooms(:, 2)), 0));
room = rooms(k, :) + [1 -1] * (q.d / 2 + 1);               % its hole opens into the compartment
shut = [V.flangeZ; q.shut + [1 -1] * (q.r - q.d / 2)];
zs = max(room(1), V.span(1) + q.r):min(room(2), V.span(2) - q.r);
[~, k] = sort(abs(zs - z0));
for further = 0:2:60
    [at, n] = pathAt(V.shell, s + first + sign(first) * further);
    S = beforeBolts(boltsAt(V, at, n), q.r, zeros(0, 1), zeros(0, 1));
    for z = [z0, zs(k)]
        if all(z + q.r <= S(:, 1) | z - q.r >= S(:, 2)) && (z == z0 ...
                || all(z + q.r + 1 <= shut(:, 1) | z - q.r - 1 >= shut(:, 2)) ...
                && all(vecnorm(used(:, 1:3) - [at, z], 2, 2) >= used(:, 4) + q.r + 1))
            return
        end
    end
end
z = NaN;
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

function [seg, A, passes] = window(sump, h, head, Q, half)
% The opening at the lowest point: between two arcs at a round bottom, a rectangle at a flat
% one, as wide as the flow Q [m³/s] asks for, at most half [rad] or 0.4 of the flat side to
% either side. A is its area [mm²], passes what goes through it without friction under the head
% [mm] at the bottom [m³/s].
speed = @(y) sqrt(2 * 9.81 * max(head - y, 0) * 1e-3);     % m/s, y in mm above the bottom
x = ((1:40) - 0.5) / 40;
if isfinite(sump.R)
    [R, r] = deal(sump.R, sump.R - h);
    ring = (R^2 - r^2) / 2;                                % area per radian
    for b = linspace(h / R, max(half, h / R), 60)
        [a, q] = meshgrid(b * x, sqrt(r^2 + (R^2 - r^2) * x));        % cells of one area
        passes = 2 * b * ring * mean(speed(R - q .* cos(a)), 'all') * 1e-6;
        if passes >= Q
            break
        end
    end
    A = 2 * b * ring;
    c = sump.low - R * sump.dir;
    a0 = atan2(sump.dir(2), sump.dir(1));
    p = @(q, a) c + q * [cos(a0 + a), sin(a0 + a)];
    seg = [arc([p(R, -b); p(R, b)], c, true), line([p(R, b); p(r, b)]), arc([p(r, b); p(r, -b)], c, false), ...
        line([p(r, -b); p(R, -b)])];
else
    most = max(0.8 * sump.flat, h / 2);
    b = min(most, max(Q / (h * mean(speed(h * x)) * 1e-6) / 2, h / 2));
    A = 2 * b * h;
    passes = A * mean(speed(h * x)) * 1e-6;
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
