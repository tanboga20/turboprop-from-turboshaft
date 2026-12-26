function P = addTo(P, Y, opts)
%ADDTO The part plan of a gearbox with its oil system: oilways, ports and the oil parts.
%   P = gbd.cad.oil.addTo(P, Y)
%   P = gbd.cad.oil.addTo(P, Y, opts)
%
%   P: the part plan (gbd.cad.partPlan) with all its parts, Y: the oil system laid out in it
%   (gbd.cad.oil.system); opts of gbd.cad.partPlan, for include, project and template.
%   Lengths in mm in the frame of the assembly, masses in kg. gbd.cad.partPlan calls this
%   for its option lube.
%
%   What changes in the parts of P:
%     housing      'Window_<k>' the oil windows in the inner walls ('Pocket'); 'OilRib_<n>' the
%                  metal round the holes, one wall thick, and the bosses of the ports ('Rod');
%                  'Trim_<k>' cuts the ribs flush with a parting face ('Pocket') where the next
%                  part has metal behind it. A rib that only reaches into the hollow of the
%                  next part keeps its shape;
%                  'BoltSeat_<k>' cuts a rib back at the washer, head or nut of a bolt of the
%                  joint ('Drill', along the bolt);
%                  'OilHole_<n>' the holes ('Drill'). The posts of the tube clamps are such ribs
%                  as well, each with the hole of its screw
%     carriers, planet pins, liners, input shaft   'OilHole_<n>'. The pins of a stage are one
%                  part: each is turned about its axis so that the same holes serve all. The
%                  liners are turned in the same way, and where their holes differ the part is
%                  split ('_b', '_c'). A jet's hole that ends at the outside of a liner without
%                  a shoulder goes on through it to the bearing
%     bearings     one that is fed through its outer ring says so in its name (Y.special)
%     A hole the layout marks open (plug) is drilled from the side with the shorter way out
%     of the part, and a press-fitted plug closes it there.
%   New parts, group 5, after the others: those of gbd.cad.oil.parts and the plugs of the
%   holes, 'oil_drill_plug_a', ... P.layout.seats says what each part sits on; a jet that sits
%   on several parts has its places in P.oil.hosts. All part numbers are written again.
%   P.mass: cad_kg stays the sum of the gearbox's own parts, now with their oilways. New are
%   oil_kg, the made parts of the oil system on this gearbox, and oil_unknown, the ids of its
%   bought parts whose mass only their maker knows. The screws and the inserts of the clamps are
%   rows of P.layout.hardware, 'clamp_screw' and 'clamp_insert'.
%   P.oil is Y with these fields more:
%     holes   struct array no, part, feature, count (alike ones in the part's instances), kind,
%             branch, serves, from, to (as drilled), d_mm, L_mm, plugged and wall_mm, the
%             thickness of the metal round it up to 5 mm; NaN for a jet's seat, a port, a pin
%             and a tube's hole, which open into a room on purpose. kind: 'line' (an oilway),
%             'jet', 'tube', 'cup' (the seat of a tube's end), 'pin', 'port' (serves then its id
%             in Y.ports), 'clamp' (the hole of a clamp's screw, serves its id), 'liner', 'slot' (the groove along a liner), 'shaft' (in the hollow
%             input shaft) and 'drain' (from a nose to the sump). The places are those in the
%             first instance of the part
%     hosts   struct array instance, on: the part each instance of a jet, a plug, a clamp and a
%             chip detector sits on
%     beside  ids of the parts that stand beside this gearbox (pump and tank)
%     dry     the gearbox before the oil system came in, for gbd.cad.designMass: its parts (id, group,
%             qty, mass_kg) and hardware_kg, the mass of its bolts, screws, pins and rings
%   Findings added to P.findings: those of Y; thin_wall (less metal round a hole than
%   housing_wall in the housing, less than seat_land beside the cut at a bolt or less than
%   1.5 mm in steel), rib_room (a rib too close to a turning
%   part) and window_blocked (a rib in an oil window). Texts in data/strings/caddrill.csv.
%   Error gbd:cad:include for an id of opts.include the plan does not have.

if nargin < 3 || isempty(opts)
    opts = struct();
end
dry = rmfield(P.parts, setdiff(fieldnames(P.parts), {'id', 'group', 'qty', 'mass_kg'}));
dry = struct('parts', reshape(dry, 1, []), 'hardware_kg', hardwareOf(P));
V = bodies(P);
H = holesOf(Y);
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
plugs = struct('part', {}, 'at', {}, 'dir', {}, 'd', {}, 't', {});

% ---- the housing
for k = find(strcmp({P.parts.kind}, 'housing'))
    mine = strcmp({H.part}, P.parts(k).id);
    windows = Y.windows(strcmp({Y.windows.in}, P.parts(k).id));
    [P.parts(k), own, more, f] = housing(P, k, H(mine), windows, Y, V);
    H = [H(~mine), own];
    plugs = [plugs, more]; %#ok<AGROW>
    F = [F, f]; %#ok<AGROW>
end

% ---- the liners of the seats
[H, P] = liners(H, P);

% ---- carriers, the input shaft and pins
for k = find(ismember({P.parts.kind}, {'carrier', 'gear', 'shaft'}))
    mine = strcmp({H.part}, P.parts(k).id);
    if any(mine)
        [P.parts(k), own, more] = carrier(P.parts(k), H(mine), groovesIn(P.parts(k), Y));
        H = [H(~mine), own];
        plugs = [plugs, more]; %#ok<AGROW>
    end
end
[H, P] = turnedAlike(H, P, 'pin');
[H, P] = turnedAlike(H, P, 'liner');

for q = H
    need = limitOf(P, q);
    if q.wall_mm < need - 1e-6
        F(end + 1) = finding('thin_wall', placeOf(q, P), q.d_mm, q.wall_mm, need); %#ok<AGROW>
    end
end

% ---- bearings with an outer ring of their own
for b = Y.branches(~cellfun(@isempty, {Y.branches.joint}))     % the groove round the teeth of a carrier's hub
    g = b.joint.groove;
    k = find(strcmp({P.parts.id}, g.in), 1);
    P.parts(k).features = [P.parts(k).features, groovesIn(P.parts(k), Y)];
    P.parts(k).volume_mm3 = P.parts(k).volume_mm3 - pi / 4 * (g.d^2 - g.d_hub^2) * diff(g.z);
    P.parts(k).mass_kg = P.parts(k).volume_mm3 * gbd.cad.material(P.parts(k).material).rho * P.parts(k).fill;
end
for k = find(ismember({P.parts.id}, Y.slotted))
    name = gbd.calc.shared.say('caddrill_slotted', {P.parts(k).name_tr, P.parts(k).name_en});
    [P.parts(k).name_tr, P.parts(k).name_en] = name{:};
end
for k = find(ismember({P.parts.id}, Y.special))
    name = gbd.calc.shared.say('caddrill_special', {P.parts(k).name_tr, P.parts(k).name_en});
    [P.parts(k).name_tr, P.parts(k).name_en] = name{:};
end

% ---- the parts of the oil system
new = gbd.cad.oil.parts(Y);
[new, plugged] = withPlugs(new, plugs);
[seats, hosts] = seatsOf(new, plugged, Y, V, P);
P.parts = [reshape(P.parts, 1, []), reshape(new, 1, [])];
P.layout.seats = [reshape(P.layout.seats, 1, []), seats];
if ~isempty(Y.clamps) && isfield(P.layout, 'hardware')
    P.layout.hardware = [reshape(P.layout.hardware, 1, []), screwsOf(Y.clamps)];
end
if isfield(opts, 'include') && ~isempty(opts.include)
    odd = setdiff(cellstr(opts.include), {P.parts.id});
    if ~isempty(odd)
        error('gbd:cad:include', 'The part plan has no part %s.', strjoin(odd, ', '));
    end
    P.parts = P.parts(ismember({P.parts.id}, cellstr(opts.include)));
end

% ---- numbers, masses, findings
[template, project] = deal([], P.project);
if isfield(opts, 'template') && ~isempty(opts.template)
    template = opts.template;
end
[P, W] = gbd.cad.numbering(P, template, project);
P.findings = P.findings(~startsWith({P.findings.code}, 'cadnumbering_'));
for k = 1:numel(W)
    F(end + 1) = struct('code', W(k).code, 'msg_tr', [W(k).msg_tr ' ' W(k).action_tr], ...
        'msg_en', [W(k).msg_en ' ' W(k).action_en]); %#ok<AGROW>
end
P.findings = [reshape(P.findings, 1, []), reshape(Y.findings, 1, []), F];
[~, order] = sort([H.no]);
P.oil = Y;
P.oil.holes = rmfield(H(order), {'open', 'first'});
P.oil.hosts = hosts;
P.oil.dry = dry;
P.oil.beside = strcat('oil_', unique({Y.equipment(~[Y.equipment.mounted]).kind}, 'stable'));
P = gbd.cad.partsMass(P);
end

function m = hardwareOf(P)
% The mass of the bolts, screws, pins and rings of a part plan [kg].
h = reshape(P.layout.hardware, 1, []);
m = sum([h.qty] .* [h.mass_kg]);
end

% ---------------------------------------------------------------- the holes of the layout

function H = holesOf(Y)
% The drillings of the branches, one row each, without those of the sleeves, which have
% their own.
H = struct('no', {}, 'part', {}, 'feature', {}, 'count', {}, 'kind', {}, 'branch', {}, 'serves', {}, 'from', {}, ...
    'to', {}, 'd_mm', {}, 'L_mm', {}, 'plugged', {}, 'wall_mm', {}, 'open', {}, 'first', {});
for b = Y.branches
    tubeInside = isempty(b.inner) && any(b.free_mm);        % the tube itself goes in
    seats = vertcat(b.jets.at);
    first = true;
    for q = b.drills
        if startsWith(q.in, 'oil_sleeve') || norm(q.to - q.from) < 1e-6
            continue
        end
        kind = 'line';
        if ~isempty(q.kind)
            kind = q.kind;
        elseif startsWith(q.in, 'planet_pin')
            kind = 'pin';
        elseif tubeInside && ~any(strcmp({b.drills.kind}, 'cup'))
            kind = 'tube';
        elseif any(vecnorm(seats - q.to, 2, 2) < 1e-6) || any(vecnorm(seats - q.from, 2, 2) < 1e-6)
            kind = 'jet';
        end
        serves = b.serves{1};
        if strcmp(kind, 'jet')
            [~, j] = min(min(vecnorm(seats - q.to, 2, 2), vecnorm(seats - q.from, 2, 2)));
            serves = b.jets(j).serves;
        elseif strcmp(kind, 'liner') && b.rotating         % the drillings to the bearing under the sleeve of a carrier
            still = b.jets([b.jets.r_mm] == 0);
            e = q.from(1:2) / norm(q.from(1:2));
            on = arrayfun(@(j) norm(j.at(1:2) / norm(j.at(1:2)) - e) < 1e-6, still);
            if any(on)
                serves = still(find(on, 1)).serves;
            end
        elseif strcmp(kind, 'shaft')
            serves = 'inp_QJ';
            if b.rotating && (isempty(b.bore) || ~strcmp(q.in, b.bore.part))
                serves = 'coupling';
            end
        end
        H(end + 1) = struct('no', numel(H) + 1, 'part', q.in, 'feature', '', 'count', 1, 'kind', kind, ...
            'branch', b.id, 'serves', serves, 'from', q.from, 'to', q.to, 'd_mm', q.d_mm, 'L_mm', NaN, ...
            'plugged', false, 'wall_mm', NaN, 'open', q.plug, 'first', first && ~startsWith(b.id, 'brg_')); %#ok<AGROW>
        first = false;
    end
    if ~isempty(b.inner)                                   % the seat of a tube that starts at a wall
        u = b.inner(2, :) - b.inner(1, :);
        at = arrayfun(@(q) min(norm(q.from - b.inner(1, :)), norm(q.to - b.inner(1, :))), b.drills);
        H(end + 1) = struct('no', numel(H) + 1, 'part', b.drills(find(at < 1e-6, 1)).in, 'feature', '', 'count', 1, ...
            'kind', 'socket', 'branch', b.id, 'serves', b.serves{1}, 'from', b.inner(1, :), ...
            'to', b.inner(1, :) + u / norm(u), 'd_mm', b.tube_mm, 'L_mm', NaN, 'plugged', false, ...
            'wall_mm', NaN, 'open', false, 'first', false); %#ok<AGROW>
    end
end
for q = reshape(Y.drains, 1, [])
    H(end + 1) = struct('no', numel(H) + 1, 'part', q.in, 'feature', '', 'count', 1, 'kind', 'drain', ...
        'branch', 'drain', 'serves', 'nose', 'from', q.from, 'to', q.to, 'd_mm', q.d_mm, 'L_mm', NaN, ...
        'plugged', false, 'wall_mm', NaN, 'open', q.plug, 'first', false); %#ok<AGROW>
end
for q = Y.ports(startsWith({Y.ports.in}, 'housing'))
    out = 0;                                               % a bought part sits on the housing itself
    if ~any(strcmp({Y.equipment.id}, q.id))
        out = gbd.cad.oil.size('entry_boss');
    end
    H(end + 1) = struct('no', numel(H) + 1, 'part', q.in, 'feature', '', 'count', 1, 'kind', 'port', ...
        'branch', '', 'serves', q.id, 'from', q.at + out * q.dir, 'to', q.at, 'd_mm', q.d_mm, 'L_mm', NaN, ...
        'plugged', false, 'wall_mm', NaN, 'open', false, 'first', false); %#ok<AGROW>
    if out == 0
        H(end).to = q.at - q.dir;
    end
end
for q = Y.clamps                                           % the screw holes in the posts of the clamps
    H(end + 1) = struct('no', numel(H) + 1, 'part', q.part, 'feature', '', 'count', 1, 'kind', 'clamp', ...
        'branch', '', 'serves', q.id, 'from', q.top, 'to', q.top + q.screw.depth * q.in, 'd_mm', q.screw.tap, 'L_mm', NaN, ...
        'plugged', false, 'wall_mm', NaN, 'open', false, 'first', false); %#ok<AGROW>
end
end

% ---------------------------------------------------------------- the housing

function [p, H, plugs, F] = housing(P, k, H, windows, Y, V)
% One part of the housing with its windows, ribs and holes.
p = P.parts(k);
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
w = V.metal;
c = gbd.cad.rule('running_clearance');

for i = 1:numel(windows)
    q = windows(i);
    args = struct('outline', q.outline, 'circles', [], 'z0', q.z0, 'z1', q.z1);
    p = before(p, feature(sprintf('Window_%d', i), 'Pocket', args));
    p.volume_mm3 = p.volume_mm3 - q.area_mm2 * (q.z1 - q.z0);
end
if ~isempty(H)
    n = 0;
    for z = partingFaces(P, k).'                           % rows [z, side the part does not have]
        n = n + 1;
        span = sort(z(1) + [0, z(2) * 60]);                % longer than any rib is thick
        far = 4 * max(abs(vertcat(V.shell.p)), [], 'all');
        p = before(p, feature(sprintf('Trim_%d', n), 'Pocket', struct('outline', [], 'circles', [0 0 far], ...
            'z0', span(1), 'z1', span(2))));
    end
end

% ---- the ribs, one wall round every hole
ribs = struct('name', {}, 'from', {}, 'to', {}, 'd', {}, 'trim', {});
bare = p.features;
for i = 1:numel(H)
    q = H(i);
    u = (q.to - q.from) / norm(q.to - q.from);
    D = q.d_mm + 2 * w;
    [back, on] = deal(0);
    switch q.kind
        case 'socket'
            continue
        case 'port'
            e = Y.equipment(strcmp({Y.equipment.id}, q.serves));
            if ~isempty(e)
                D = max([e.D, q.d_mm]) + 4;                % a flat for the face of the bought part
            end
            q.to = q.from + u * (metalFrom(bare, q.from, u, D / 2) + 1);
        case 'tube'
            q.to = q.from + u * (metalFrom(bare, q.from, u, D / 2) + 1);
        case 'clamp'
            e = Y.clamps(strcmp({Y.clamps.id}, q.serves));
            D = e.D;
            q.to = e.foot + u;                             % the post goes on into the wall
        case 'cup'
            D = 2 * bossOf(q.d_mm);
            on = 1;                                        % into the rib of the oilway behind it
        otherwise
            if q.open
                back = w + widest(H, q, q.from) / 2;       % its blind ends, as far as the ribs
                on = w + widest(H, q, q.to) / 2;           % that cross it there
                if strcmp(q.kind, 'drain')
                    on = 0;                                % open into the nose
                end
            elseif q.first
                on = q.d_mm / 2 + w;                       % round the hole that crosses its end
            end
    end
    [r, tight] = ribOf(q, u, D, back, on, V, c);
    r.name = sprintf('OilRib_%d', q.no);
    r.trim = meetsNext(P, k, r);
    ribs(end + 1) = orderfields(r, ribs); %#ok<AGROW>
    if tight && ~strcmp(q.kind, 'port')
        F(end + 1) = finding('rib_room', placeOf(q, P), c); %#ok<AGROW>
    end
end
p = gbd.cad.oil.drill(p, ribs, []);

% ---- the holes
solid = p.features;                                        % the metal round a hole without the cuts at the bolts
plugs = struct('part', {}, 'at', {}, 'dir', {}, 'd', {}, 't', {});
holes = struct('name', {}, 'from', {}, 'to', {}, 'd', {});
gone = false(1, numel(H));
for i = 1:numel(H)
    q = H(i);
    u = (q.to - q.from) / norm(q.to - q.from);
    switch q.kind
        case {'port', 'socket'}
            [deep, gone(i)] = throughFirst(solid, q.from, u, q.d_mm / 2);
            q.to = q.from + u * deep;
            q.kind = strrep(q.kind, 'socket', 'tube');
        case {'tube', 'cup', 'clamp'}                      % as long as the layout says
        otherwise
            if any(strcmp(q.kind, {'line', 'drain'}))
                % the wall a slanted hole opens in is not square to it
                q.wall_mm = wallOf(solid, q, 0.05 + min(abs(u(3)), norm(u(1:2))) * (q.d_mm / 2 + 5));
            end
            q = emerged(solid, q, false);
            if q.open
                sides = 1:2;
                if strcmp(q.kind, 'drain')
                    sides = 1;                             % its other end opens into the nose
                end
                [q, more] = toolSide(solid, q, p.id, false, sides);
                plugs = [plugs, more]; %#ok<AGROW>
            end
    end
    q.feature = sprintf('OilHole_%d', q.no);
    q.L_mm = norm(q.to - q.from);
    H(i) = q;
    if ~gone(i)
        holes(end + 1) = named(struct('from', q.from, 'to', q.to, 'd', q.d_mm), q.feature); %#ok<AGROW>
    end
end
H = H(~gone);
[cuts, more] = seatCuts(V, p, ribs, H);
F = [F, more];
p = gbd.cad.oil.drill(p, [], [cuts, holes]);

% ---- a rib must not close a window
for q = windows
    left = freeArea(p.features(strcmp({p.features.type}, 'Rod')), q);
    if left < 0.98 * q.area_mm2 && left < q.need_mm2
        name = 'other';
        if any(strcmp(q.wall, {'stage', 'ring', 'inner'}))
            name = q.wall;
        end
        F(end + 1) = finding('window_blocked', gbd.calc.shared.say(['cadoil_wall_' name]), q.z0, left, q.need_mm2); %#ok<AGROW>
    end
end
end

function [C, F] = seatCuts(V, p, ribs, H)
% The cuts at the seats of the bolts in the ribs of the housing part p, round bars along the bolt from the
% face of the flange to the end of the ribs that reach washer, head or nut there (private/seatsFree).
% H: the holes of the part. A hole beside a cut with less than seat_land of metal is a finding.
C = struct('name', {}, 'from', {}, 'to', {}, 'd', {});
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
land = gbd.cad.oil.size('seat_land');
S = V.washers;
Z = p.features(strcmp({p.features.name}, 'Flange'));       % each half has the bolt ends on its own face
for i = 1:size(S, 1) * ~isempty(Z)
    rear = i <= size(S, 1) / 2;
    face = S(i, 3 + rear);
    if Z(1).args.z0 > face + 1e-6 || Z(1).args.z1 < face - 1e-6
        continue
    end
    far = [];
    for r = ribs
        if bodyGap(r.from, r.to, r.d / 2, S(i, :)) < -1e-6
            t = (0:0.02:1).';
            X = r.from + t * (r.to - r.from);
            over = hypot(X(:, 1) - S(i, 1), X(:, 2) - S(i, 2)) < S(i, 5) + r.d / 2 + norm(r.to - r.from) * 0.02;
            far = [far; X(over, 3) + (1 - 2 * rear) * (r.d / 2 + 1)]; %#ok<AGROW>
        end
    end
    if isempty(far)
        continue
    end
    if rear
        far = min([far; S(i, 3)]);
    else
        far = max([far; S(i, 4)]);
    end
    C(end + 1) = struct('name', sprintf('BoltSeat_%d', numel(C) + 1), 'from', [S(i, 1:2), face], 'to', [S(i, 1:2), far], ...
        'd', 2 * (S(i, 5) + gbd.cad.oil.size('seat_play'))); %#ok<AGROW>
    for q = H
        g = bodyGap(q.from, q.to, q.d_mm / 2, [S(i, 1:2), sort([face, far]), C(end).d / 2]);
        if g < land - 1e-6
            F(end + 1) = finding('thin_wall', placeOf(q, struct('parts', p)), q.d_mm, max(g, 0), land); %#ok<AGROW>
        end
    end
end
end

function p = before(p, f)
% The feature f ahead of the ribs, the bosses and the bores.
names = {p.features.name};
k = find(startsWith(names, {'Trim_', 'Boss_', 'Bore_', 'FlangeHoles'}), 1);
if isempty(k)
    k = numel(names) + 1;
end
p.features = [p.features(1:k - 1), f, p.features(k:end)];
end

function f = feature(name, type, args)
f = struct('name', name, 'type', type, 'body', 'PartBody', 'count', 1, 'args', args);
end

function r = named(r, name)
r = struct('name', name, 'from', r.from, 'to', r.to, 'd', r.d);
end

function z = partingFaces(P, k)
% The ends of a housing part at which another one follows: rows [z side].
mine = spanOf(P.parts(k));
z = zeros(0, 2);
for p = P.parts(strcmp({P.parts.kind}, 'housing'))
    other = spanOf(p);
    if abs(other(1) - mine(2)) < 1e-6
        z(end + 1, :) = [mine(2), 1]; %#ok<AGROW>
    elseif abs(other(2) - mine(1)) < 1e-6
        z(end + 1, :) = [mine(1), -1]; %#ok<AGROW>
    end
end
z = unique(z, 'rows');
end

function tf = meetsNext(P, k, r)
% Whether a rib of the housing part k runs into the metal of another housing part.
tf = false;
L = norm(r.to - r.from);
u = (r.to - r.from) / L;
A = r.from;
for share = [0.25 0.5 0.75 1]
    A = [A; ring(r.from, u, share * r.d / 2, 24)]; %#ok<AGROW>
end
for i = find(strcmp({P.parts.kind}, 'housing'))
    if i ~= k
        [~, ~, len] = metalOn(P.parts(i).features, A, u, L);
        tf = tf || any(len > 1e-6);
    end
end
end

function z = spanOf(p)
% Where a housing part starts and ends, its bearing bosses aside.
f = p.features(strcmp({p.features.type}, 'Pad') & ~startsWith({p.features.name}, 'Boss_'));
z = [min(arrayfun(@(q) q.args.z0, f)), max(arrayfun(@(q) q.args.z1, f))];
end

function [r, tight] = ribOf(q, u, D, back, on, V, c)
% The rib round a hole, its overlength taken back and then its diameter made smaller where
% it would come too close to what turns.
tight = false;
for share = [1 0.75 0.5 0.25 0]
    r = struct('from', q.from - share * back * u, 'to', q.to + share * on * u, 'd', D);
    if flatGap(r, V.turning) >= c - 1e-6
        return
    end
end
while r.d > q.d_mm + 4
    r.d = max(r.d - 1, q.d_mm + 4);
    if flatGap(r, V.turning) >= c - 1e-6
        return
    end
end
tight = true;
end

function g = flatGap(r, S)
% The distance [mm] of a round bar with flat ends to upright cylinders, rows [x y z0 z1 R].
R = r.d / 2;
L = norm(r.to - r.from);
u = (r.to - r.from) / L;
cut = min(R, L / 2 - 1e-9);
g = min(bodyGap(r.from + cut * u, r.to - cut * u, R, S));
X = [ring(r.from, u, R, 36); ring(r.to, u, R, 36); ring(r.from, u, R / 2, 12); ring(r.to, u, R / 2, 12)];
for s = S.'
    g = min([g; hypot(max(hypot(X(:, 1) - s(1), X(:, 2) - s(2)) - s(5), 0), max(max(s(3) - X(:, 3), X(:, 3) - s(4)), 0))]);
end
end

function X = ring(at, u, R, n)
% n points on a circle of the radius R round the axis u.
E = null(u).';
t = 2 * pi * (1:n).' / n;
X = at + R * (cos(t) * E(1, :) + sin(t) * E(2, :));
end

function s = metalFrom(features, from, u, R)
% How far from its start the edge of a bar has met metal all round.
[t, on] = metalOn(features, [ring(from, u, R, 24); from], u, 200);
s = 0;
for i = 1:size(on, 1)
    k = find(on(i, :), 1);
    if ~isempty(k) && t(i, k) < 40                         % a line past the edge meets another wall
        s = max(s, t(i, k));
    end
end
end

function [s, none] = throughFirst(features, from, u, R)
% How far a hole has to go to leave the first metal it meets with its whole circle; none is
% true where there is hardly any.
A = [ring(from, u, R, 24); ring(from, u, R / 2, 8); from];
[t, on] = metalOn(features, A + 1e-6 * u, u, 200);
s = 0;
for i = 1:size(on, 1)
    k = find(on(i, :), 1);
    if ~isempty(k) && t(i, k) < 1
        stop = find(~on(i, k:end), 1);
        if ~isempty(stop)
            s = max(s, t(i, k + stop - 1));
        end
    end
end
none = s < 0.6;
s = s + 0.5;
end

function q = emerged(features, q, tip)
% A hole whose end lies on a round skin, made longer until its whole circle is out of the
% metal. An end with metal ahead of its middle is blind or opens into another hole, and stays
% where it is; but with tip true the first end of a jet's seat, sunk into a slanted face, is
% opened as well.
MOST = 10;                                                 % mm, more than any skin bends over a hole
u = (q.to - q.from) / norm(q.to - q.from);
ends = {q.from, -u; q.to, u};
more = [0 0];
for i = 1:2
    A = [ends{i, 1}; ring(ends{i, 1}, u, 0.499 * q.d_mm, 24)] + 1e-6 * ends{i, 2};
    [t, on] = metalOn(features, A, ends{i, 2}, MOST);
    sunk = tip && i == 1 && strcmp(q.kind, 'jet');
    if on(1, 1) && ~sunk
        continue
    end
    for k = 1:size(on, 1)
        if ~on(k, 1)
            continue
        end
        stop = find(~on(k, :), 1);
        if isempty(stop)
            more(i) = 0;                                   % the metal goes on
            break
        end
        more(i) = max(more(i), t(k, stop) + 0.05);
    end
end
q.from = q.from - more(1) * u;
q.to = q.to + more(2) * u;
end

function A = freeArea(ribs, q)
% The area of a window that no rib stands in, on a grid of about 3000 points.
if isempty(ribs)
    A = q.area_mm2;
    return
end
xy = vertcat(q.outline.p);
lo = min(xy) - q.h;
hi = max(xy) + q.h;
step = sqrt(q.area_mm2 / 3000);
[x, y] = meshgrid(lo(1) + step / 2:step:hi(1), lo(2) + step / 2:step:hi(2));
A = [x(:), y(:), repmat(q.z0, numel(x), 1)];
hole = feature('Window', 'Pad', struct('outline', q.outline, 'circles', [], 'z0', q.z0 - 1, 'z1', q.z1 + 1));
[~, ~, in] = metalOn(hole, A, [0 0 1], q.z1 - q.z0);
A = A(in > 0, :);
[~, ~, len] = metalOn(ribs, A, [0 0 1], q.z1 - q.z0);
A = q.area_mm2 * nnz(len < 1e-2) / max(size(A, 1), 1);
end

% ---------------------------------------------------------------- shared by housing and carrier

function [q, plug] = toolSide(features, q, id, across, sides)
% A hole with an open end, made longer to the side with the shorter way out of the part, from
% which the tool comes, and the plug that closes it there. Without metal on that side the
% hole is open where the oil enters, and stays so. A side on which less than SKIN is left
% beside the hole, as under the outside of a hub, is taken only when the other is no better.
% across: the hole goes on over a gap in the part, as from a pin's hole to the rim of a
% carrier; else it ends behind the first metal, so that no other wall is opened. sides: the
% ends the tool may come from, 1 for from and 2 for to, both when left out.
FAR = 1500;                                                % mm, past any part
TOP = 1;                                                   % mm of metal a plug needs at least
EVEN = 1;                                                  % mm by which a skin bends over a hole at most
SKIN = 1.5;                                                % mm, the least metal round a hole in steel
SUNK = 0.2;                                                % mm a plug lies below the skin: nothing stands out
plug = struct('part', {}, 'at', {}, 'dir', {}, 'd', {}, 't', {});
if nargin < 5
    sides = 1:2;
end
u = (q.to - q.from) / norm(q.to - q.from);
ends = {q.from, -u; q.to, u};
n = 12;
beside = 0.5:0.5:5;
[way, last, run, low, skin] = deal(zeros(1, 2));
for i = 1:2
    A = ring(ends{i, 1}, u, 0.499 * q.d_mm, n);
    for x = beside
        A = [A; ring(ends{i, 1}, u, q.d_mm / 2 + 0.999 * x, n)]; %#ok<AGROW>
    end
    [t, on] = metalOn(features, A, ends{i, 2}, FAR);
    [out, piece] = deal(zeros(size(on, 1), 1));            % where each line comes out, and its last piece of metal
    for k = 1:size(on, 1)
        e = find(on(k, :), 1, 'last');
        if isempty(e)
            continue
        end
        if k <= n
            way(i) = max(way(i), t(k, e + 1));
        end
        if ~across
            e = find(~on(k, :), 1) - 1;
            if e < 1
                continue
            end
        end
        s = find(~on(k, 1:e), 1, 'last');
        if isempty(s)
            s = 0;
        end
        out(k) = t(k, e + 1);
        piece(k) = t(k, e + 1) - t(k, s + 1);
    end
    low(i) = min(out(1:n));
    last(i) = max(out(1:n));
    run(i) = min([low(i); piece(1:n)]);
    held = min(reshape(out(n + 1:end), n, []), [], 1) >= low(i) - EVEN;
    k = find([~held, true], 1) - 1;                        % the rings that hold, from the hole outwards
    if k > 0
        skin(i) = beside(k);
    end
    if skin(i) < SKIN || last(i) - low(i) > EVEN
        way(i) = way(i) + FAR;
    end
end
way(setdiff(1:2, sides)) = Inf;
[~, i] = min(way);
if run(i) < TOP
    return
end
if i == 1
    q.from = q.from - u * (last(1) + 0.5);
else
    q.to = q.to + u * (last(2) + 0.5);
end
if across
    q.wall_mm = min(q.wall_mm, skin(i));                   % in the housing the rib ends flat at the plug
end
sunk = min(SUNK, run(i) - TOP);
t = min(gbd.cad.oil.size('plug_t'), run(i) - sunk);
q.plugged = true;
plug(1) = struct('part', id, 'at', ends{i, 1} + (low(i) - sunk - t) * ends{i, 2}, 'dir', ends{i, 2}, 'd', q.d_mm, 't', t);
end

function wall = wallOf(features, q, margin)
% The thickness of the metal all round a hole [mm], up to 5: the widest ring of lines beside
% it that lies in metal from end to end. The lines begin and end the margin [mm] inside the
% hole's ends, behind the groove or the slant of the face it opens in.
u = (q.to - q.from) / norm(q.to - q.from);
margin = min(margin, 0.4 * norm(q.to - q.from));        % some of a short hole is left
from = q.from + margin * u;
L = norm(q.to - q.from) - 2 * margin;
wall = 0;
for x = [0.5 1 1.5 2 2.5 3 3.5 4 4.5 5]
    [~, ~, len] = metalOn(features, ring(from, u, q.d_mm / 2 + 0.999 * x, 24), u, L);
    if any(len < L - 1e-3)
        return
    end
    wall = x;
end
end

function need = limitOf(P, q)
% The least metal round a hole: a wall in the housing, 1.5 mm in steel, as thin as an edge
% beside the grooves of the transfer sleeve.
need = 1.5;
if strcmp(P.parts(strcmp({P.parts.id}, q.part)).kind, 'housing')
    need = min(gbd.cad.rule('housing_wall'), 5);           % beside the cut at a bolt: seatCuts
end
end

% ---------------------------------------------------------------- carriers

function d = widest(H, q, x)
% The bore of the widest other hole of the same branch that meets the hole q at its end x.
d = 0;
for o = H(strcmp({H.branch}, q.branch) & [H.no] ~= q.no)
    if min(norm(o.from - x), norm(o.to - x)) < o.d_mm
        d = max(d, o.d_mm);
    end
end
end

function f = groovesIn(p, Y)
% The oil groove round the teeth in the hub of the part p as a feature, none in most parts.
f = p.features([]);
for b = Y.branches(~cellfun(@isempty, {Y.branches.joint}))
    g = b.joint.groove;
    if strcmp(g.in, p.id)
        z = g.z - p.instances(1).t(3);
        f(end + 1) = feature('OilGroove', 'Pocket', struct('outline', [], 'circles', [0 0 g.d], 'z0', z(1), 'z1', z(2))); %#ok<AGROW>
    end
end
end

function [p, H, plugs] = carrier(p, H, grooves)
% The oilways of a planet carrier, drilled in its own frame. grooves: its oil groove, which is
% cut later and has to leave metal round the holes as well.
i = p.instances(1);
solid = p.features;
plugs = struct('part', {}, 'at', {}, 'dir', {}, 'd', {}, 't', {});
holes = struct('name', {}, 'from', {}, 'to', {}, 'd', {});
for k = 1:numel(H)
    q = H(k);
    q = inPart(q, i);
    if any(strcmp(q.kind, {'line', 'shaft', 'inward'}))
        q.wall_mm = wallOf([solid, grooves], q, 1);
    end
    q = emerged(solid, q, true);
    if q.open
        sides = 1:2;
        if strcmp(q.kind, 'inward')
            [sides, q.kind] = deal(1, 'line');
        end
        [q, more] = toolSide(solid, q, p.id, true, sides);
        for m = more
            m.at = m.at * i.R.' + i.t;
            m.dir = m.dir * i.R.';
            plugs(end + 1) = m; %#ok<AGROW>
        end
    end
    q.feature = sprintf('OilHole_%d', q.no);
    q.L_mm = norm(q.to - q.from);
    holes(end + 1) = named(struct('from', q.from, 'to', q.to, 'd', q.d_mm), q.feature); %#ok<AGROW>
    q.from = q.from * i.R.' + i.t;
    q.to = q.to * i.R.' + i.t;
    H(k) = q;
end
p = gbd.cad.oil.drill(p, [], holes);
end

function q = inPart(q, i)
% A hole in the frame of a part, i the instance it lies in.
q.from = (q.from - i.t) * i.R;
q.to = (q.to - i.t) * i.R;
end

% ---------------------------------------------------------------- pins and liners

function [H, P] = liners(H, P)
% The holes through the liners: a jet's seat that ends at the outside of a liner goes on
% through it to the bearing.
for p = P.parts(strcmp({P.parts.kind}, 'liner'))
    rz = vertcat(p.profile.p);
    ro = max(rz(:, 1));
    for i = p.instances
        z = i.t(3) + [min(rz(:, 2)), max(rz(:, 2))];
        for q = H(strcmp({H.kind}, 'jet') & startsWith({H.part}, 'housing'))
            u = (q.to - q.from) / norm(q.to - q.from);
            r = q.to(1:2) - i.t(1:2);
            ri = boreAt(p.profile, q.to(3) - i.t(3));      % a liner for two bearings has two bores
            if q.to(3) < z(1) || q.to(3) > z(2) || norm(r) < ri + 1e-6 || norm(r) > ro + 0.5 || abs(u(3)) > 1e-6
                continue
            end
            q.part = p.id;
            q.kind = 'liner';
            q.from = [i.t(1:2) + (ro + 0.5) * r / norm(r), q.to(3)];
            q.to = [i.t(1:2) + (ri - 0.5) * r / norm(r), q.to(3)];
            q.no = max([H.no]) + 1;
            H(end + 1) = q; %#ok<AGROW>
        end
    end
end
end

function r = boreAt(profile, z)
% The radius of the bore of a turned part at the height z, Inf beside the part.
r = Inf;
for e = reshape(profile, 1, [])
    [a, b] = deal(e.p(1, :), e.p(2, :));
    if min(a(2), b(2)) - 1e-6 <= z && max(a(2), b(2)) + 1e-6 >= z
        s = (z - a(2)) / (b(2) - a(2));
        if abs(b(2) - a(2)) < 1e-6
            s = [0 1];
        end
        r = min([r, a(1) + s * (b(1) - a(1))]);
    end
end
end

function [H, P] = turnedAlike(H, P, kind)
% The holes of parts that stand several times in the gearbox: each instance is turned about
% its axis until its holes lie as in the first one. Where they do not match the part is split.
for k = find(strcmp({P.parts.kind}, kind))
    p = P.parts(k);
    mine = find(strcmp({H.part}, p.id));
    if isempty(mine)
        continue
    end
    n = numel(p.instances);
    at = vertcat(p.instances.t);
    mid = (vertcat(H(mine).from) + vertcat(H(mine).to)) / 2;
    sets = cell(1, n);
    own = cell(1, n);
    far = mid(:, 3) - at(:, 3).';                          % on one axis the nearest one below counts
    d = hypot(mid(:, 1) - at(:, 1).', mid(:, 2) - at(:, 2).') + 1e-3 * far + 1e3 * (far < -1e-6);
    [~, nearest] = min(d, [], 2);
    for i = 1:n
        own{i} = mine(nearest == i);
        rows = zeros(0, 7);
        a = 0;
        for j = 1:numel(own{i})
            q = inPart(H(own{i}(j)), p.instances(i));
            if strcmp(q.kind, 'liner')
                past = 0.8;                                % the hole starts 0.5 mm outside the liner
                if any(strcmp({p.params.name}, 'groove_t'))
                    past = p.params(strcmp({p.params.name}, 'groove_t')).value + 0.3;       % behind the oil groove
                end
                H(own{i}(j)).wall_mm = wallOf(p.features, q, past);
            end
            if ~strcmp(q.kind, 'slot')
                q = emerged(p.features, q, false);
            end
            local = [q.from; q.to] * p.instances(i).R.';   % about the axis, not turned yet
            if j == 1
                [~, e] = max(hypot(local(:, 1), local(:, 2)));
                a = atan2d(local(e, 2), local(e, 1));
                turn = [cosd(a), -sind(a), 0; sind(a), cosd(a), 0; 0 0 1];
            end
            local = local * turn;
            rows(end + 1, :) = [local(1, :), local(2, :), q.d_mm]; %#ok<AGROW>
        end
        if ~isempty(own{i})
            p.instances(i).R = turn;
            p.instances(i).phase = a;
        end
        sets{i} = rows;
    end
    % the instances with the same holes
    group = zeros(1, n);
    for i = 1:n
        for j = 1:i - 1
            if isequal(size(sets{i}), size(sets{j})) && alike(sets{i}, sets{j})
                group(i) = group(j);
                break
            end
        end
        if group(i) == 0
            group(i) = max(group) + 1;
        end
    end
    made = p([]);
    drop = [];
    for g = 1:max(group)
        in = find(group == g);
        drop = [drop, own{in(2:end)}]; %#ok<AGROW>
        q = p;
        if g > 1
            q.id = sprintf('%s_%s', p.id, 'a' + g - 1);
            q.name_tr = sprintf('%s (%s)', p.name_tr, 'a' + g - 1);
            q.name_en = sprintf('%s (%s)', p.name_en, 'a' + g - 1);
        end
        q.instances = p.instances(in);
        for i = 1:numel(in)
            q.instances(i).name = sprintf('%s.%d', q.id, i);
        end
        q.qty = numel(in);
        rows = sets{in(1)};
        holes = struct('name', {}, 'from', {}, 'to', {}, 'd', {});
        for j = 1:size(rows, 1)
            name = sprintf('OilHole_%d', H(own{in(1)}(j)).no);
            holes(j) = struct('name', name, 'from', rows(j, 1:3), 'to', rows(j, 4:6), 'd', rows(j, 7));
            h = own{in(1)}(j);
            H(h).feature = name;
            H(h).part = q.id;
            H(h).count = numel(in);
            H(h).L_mm = norm(rows(j, 4:6) - rows(j, 1:3));
            H(h).from = rows(j, 1:3) * q.instances(1).R.' + q.instances(1).t;
            H(h).to = rows(j, 4:6) * q.instances(1).R.' + q.instances(1).t;
        end
        made(end + 1) = gbd.cad.oil.drill(q, [], holes); %#ok<AGROW>
    end
    if numel(made) > 1
        s = P.layout.seats(strcmp({P.layout.seats.part}, p.id));
        for q = made(2:end)
            s.part = q.id;
            P.layout.seats(end + 1) = s;
        end
    end
    P.parts(k) = made(1);
    P.parts = [P.parts, made(2:end)];
    H(drop) = [];
end
end

function tf = alike(a, b)
% The same holes, whatever their order.
tf = all(abs(sortrows(round(a, 5)) - sortrows(round(b, 5))) < 2e-5, 'all');
end

% ---------------------------------------------------------------- the new parts

function [new, on] = withPlugs(new, plugs)
% The plugs of the holes, alike ones one part; on: {part, the part it sits on}.
on = cell(0, 2);
if isempty(plugs)
    return
end
[sizes, ~, which] = unique(round([[plugs.d]; [plugs.t]].', 6), 'rows');
for k = 1:size(sizes, 1)
    p = gbd.cad.oil.plug(['oil_drill_plug_' char('a' + k - 1)], sizes(k, 1), sizes(k, 2));
    name = gbd.calc.shared.say('caddrill_plug', sizes(k, 1));
    [p.name_tr, p.name_en] = name{:};
    p.params(strcmp({p.params.name}, 'd')).source = 'calc:gbd.cad.oil.routes';
    for q = plugs(which == k)
        n = numel(p.instances) + 1;
        p.instances(n) = struct('name', sprintf('%s.%d', p.id, n), 'R', frameOf(q.dir), 't', q.at, ...
            'explode', [0 0 0], 'phase', 0);
        on(end + 1, :) = {p.instances(n).name, q.part}; %#ok<AGROW>
    end
    p.qty = numel(p.instances);
    new = [reshape(new, 1, []), p];
end
end

function [seats, hosts] = seatsOf(new, plugged, Y, V, P)
% What each new part sits on, and each instance of a jet or a plug.
hosts = struct('instance', {}, 'on', {});
seats = struct('part', {}, 'on', {});
tubes = {};                                                % {branch, id of its last tube}
n = 0;
for b = Y.branches
    for route = {b.route, b.inner}
        if ~isempty(route{1})
            n = n + 1;
            tubes(end + 1, :) = {b.id, ['oil_tube_' letters(n)]}; %#ok<AGROW>
        end
    end
end
for p = reshape(new, 1, [])
    on = '';
    if startsWith(p.id, 'oil_manifold')
        on = housingAt(P, (Y.manifold.z0 + Y.manifold.z1) / 2);
    elseif startsWith(p.id, 'oil_tube_')
        k = find(strcmp(tubes(:, 2), p.id));
        on = 'oil_manifold';
        if k > 1 && strcmp(tubes{k - 1, 1}, tubes{k, 1})   % a tube that starts at a wall
            b = Y.branches(strcmp({Y.branches.id}, tubes{k, 1}));
            on = b.drills(1).in;
        end
    elseif startsWith(p.id, 'oil_jet_')
        for i = p.instances
            [b, q] = jetAt(Y, i.t);
            own = b.drills(arrayfun(@(d) ~isempty(q) && min(norm(d.to - q.at), norm(d.from - q.at)) < 1e-6, b.drills));
            if isempty(own)                                % it stands at the end of its tube
                hosts(end + 1) = struct('instance', i.name, 'on', tubes{find(strcmp(tubes(:, 1), b.id), 1, 'last'), 2}); %#ok<AGROW>
            else
                hosts(end + 1) = struct('instance', i.name, 'on', own(1).in); %#ok<AGROW>
            end
        end
        on = hosts(find(strcmp({hosts.instance}, p.instances(1).name), 1)).on;
    elseif startsWith(p.id, 'oil_clamp')
        for i = p.instances
            [~, k] = min(vecnorm(vertcat(Y.clamps.at) - i.t, 2, 2));
            hosts(end + 1) = struct('instance', i.name, 'on', Y.clamps(k).part); %#ok<AGROW>
        end
        on = hosts(find(strcmp({hosts.instance}, p.instances(1).name), 1)).on;
    elseif startsWith(p.id, 'oil_sleeve_ring')             % shrunk into the sleeve of the same stage
        on = erase(p.id, '_ring');
    elseif startsWith(p.id, 'oil_sleeve')
        b = Y.branches(strcmp({Y.branches.id}, ['carrier' extractAfter(p.id, 'oil_sleeve')]));
        on = V.walls(b.sleeve.wall).host;
        if b.sleeve.liner > 0
            on = V.liners(b.sleeve.liner).part;
        end
    elseif strcmp(p.id, 'oil_coupling_ring')
        has = Y.branches(~cellfun(@isempty, {Y.branches.joint}));
        on = has(1).joint.part;
    elseif startsWith(p.id, 'oil_bore_')
        has = Y.branches(~cellfun(@isempty, {Y.branches.bore}));
        on = has(1).bore.part;
    elseif startsWith(p.id, 'oil_pin_plug')
        pins = arrayfun(@(b) b.drills(find(startsWith({b.drills.in}, 'planet_pin'), 1)).in, ...
            Y.branches([Y.branches.rotating]), 'UniformOutput', false);
        on = pins{1};
        for b = Y.branches([Y.branches.rotating])
            for i = p.instances
                if any(vecnorm(b.pins.at - i.t(1:2), 2, 2) < 1e-6) && i.t(3) > b.pins.z0 - 1 && i.t(3) < b.pins.z1 + 1
                    hosts(end + 1) = struct('instance', i.name, 'on', ...
                        b.drills(find(startsWith({b.drills.in}, 'planet_pin'), 1)).in); %#ok<AGROW>
                end
            end
        end
    elseif startsWith(p.id, 'oil_drill_plug')
        for i = p.instances
            hosts(end + 1) = struct('instance', i.name, 'on', plugged{strcmp(plugged(:, 1), i.name), 2}); %#ok<AGROW>
        end
        on = plugged{strcmp(plugged(:, 1), p.instances(1).name), 2};
    else
        e = Y.equipment(strcmp(strcat('oil_', {Y.equipment.kind}), p.id));
        q = Y.ports(ismember({Y.ports.id}, {e.id}));
        if e(1).mounted
            on = 'oil_manifold';
            if ~isempty(q) && ~strcmp(q(1).in, 'oil_manifold')
                on = q(1).in;
            end
        end
        for i = 1:numel(p.instances) * (numel(p.instances) > 1)
            hosts(end + 1) = struct('instance', p.instances(i).name, 'on', q(strcmp({q.id}, e(i).id)).in); %#ok<AGROW>
        end
    end
    seats(end + 1) = struct('part', p.id, 'on', on); %#ok<AGROW>
end
end

function [b, q] = jetAt(Y, t)
% The branch and the jet whose foot stands at t.
for b = Y.branches
    for q = b.jets([b.jets.nozzle])
        if norm(q.at - q.L_mm * q.aim - t) < 1e-6
            return
        end
    end
end
q = [];
end

function H = screwsOf(clamps)
% The screws of the clamps and the wire inserts of their holes, bought and not modelled.
s = clamps(1).screw;
rho = gbd.cad.material('carb_steel').rho;
name = [gbd.calc.shared.say('cadoil_clamp_screw'); gbd.calc.shared.say('cadplan_hold_insert')];
[~, tr, en] = gbd.cad.rule('hold_edge');
screw = sqrt(3) / 2 * s.s^2 * s.head + pi / 4 * (s.d - 0.6495 * s.P)^2 * s.L;
wire = pi * s.d * 0.65 * s.P * s.insert;                   % lies between two threads 0.65 P apart
n = numel(clamps);
H = struct('id', {'clamp_screw', 'clamp_insert'}, 'name_tr', name(:, 1).', 'name_en', name(:, 2).', ...
    'size', {sprintf('%s x %g - %s', s.thread, s.L, s.class), sprintf('%s x %g mm', s.thread, s.insert)}, ...
    'thread', {s.thread, ''}, 'class', {s.class, ''}, 'standard', {'ISO 4017', 'DIN 8140'}, 'qty', n, ...
    'grip_mm', {2 * clamps(1).band, NaN}, 'mass_kg', {screw * rho, wire * rho}, 'source_tr', tr, 'source_en', en);
H = gbd.cad.plan.madeOf(H, {'bolt', 'other'}, s.class);
why = gbd.calc.shared.say('cadoil_clamp_class');
[H(1).class_source_tr, H(1).class_source_en] = deal(why{:});
end

function id = housingAt(P, z)
% The housing part at the height z, the nearest one.
halves = P.parts(strcmp({P.parts.kind}, 'housing'));
gap = arrayfun(@(p) max([0, [1 -1] .* (spanOf(p) - z)]), halves);
[~, k] = min(gap);
id = halves(k).id;
end

function s = letters(k)
% a, b, ..., z, aa, ab, ... as gbd.cad.oil.parts names the tubes.
s = '';
while k > 0
    s = [char('a' + mod(k - 1, 26)), s]; %#ok<AGROW>
    k = floor((k - 1) / 26);
end
end

% ---------------------------------------------------------------- texts

function f = finding(code, varargin)
msg = gbd.calc.shared.say(['caddrill_' code], varargin{:});
f = struct('code', code, 'msg_tr', msg{1}, 'msg_en', msg{2});
end

function t = placeOf(q, P)
% The part a hole lies in and what it feeds, {tr, en}.
p = P.parts(strcmp({P.parts.id}, q.part));
key = q.serves;
if strcmp(q.kind, 'drain')
    t = gbd.calc.shared.say('caddrill_place', {p.name_tr, p.name_en}, gbd.calc.shared.say('caddrill_nose'));
    return
elseif strcmp(q.kind, 'port')
    t = gbd.calc.shared.say('caddrill_place', {p.name_tr, p.name_en}, gbd.calc.shared.say(['cadoil_port_' key]));
    return
elseif strcmp(q.kind, 'clamp')
    t = gbd.calc.shared.say('caddrill_place', {p.name_tr, p.name_en}, gbd.calc.shared.say('caddrill_clamp'));
    return
end
if startsWith(q.branch, 'carrier') && startsWith(key, 'stage') && ~endsWith(key, {'_sp', '_pr'})
    key = [key '_brg'];
end
to = gbd.cad.oil.label(key);
t = gbd.calc.shared.say('caddrill_place', {p.name_tr, p.name_en}, to);
end
