function Y = system(P, lube, opts)
%SYSTEM The oil system that fits a gearbox: jets, lines, manifold, sump and equipment.
%   Y = gbd.cad.oil.system(P, lube)
%   Y = gbd.cad.oil.system(P, lube, opts)
%
%   P: the part plan (gbd.cad.partPlan), not changed; lube: the oil its parts ask for
%   (gbd.cad.oil.supply(res) or supply(res, in)). opts, every field optional:
%     down    [x y] the direction in which the weight pulls; [0 -1], so that an offset input
%             axis lies above the propeller axis
%     turn    1 for a propeller that turns anticlockwise seen from the front, that is
%             clockwise seen from behind, -1 for the other way; 1
%     sump    true for the sump alone: Y then has only the field short of gbd.cad.oil.ports, how
%             much too high the oil stands [mm] (gbd.cad.oil.sumpRoom); false
%   Lengths in mm in the frame of the assembly, flows in L/min.
%
%   Fields of Y:
%     version, arch, down, turn
%     branches    the lines to the jets (gbd.cad.oil.routes), as gbd.calc.lube.circuit takes
%                 them
%     manifold    the block they start from: at (middle of its main gallery at z0), n
%                 (outwards), t (across), z0, z1, W, H, d_main, level (gallery over the
%                 housing), inner and outer (its faces over the gallery), raw (the second
%                 gallery over the first), outlets (rows [z side d], side 1 along t, -1
%                 against it), tops (rows [z d r], holes in the outer face down to the
%                 main gallery (r 0) or to the second one (r 1)); [] without a branch
%     ports       struct array id, kind, at, dir (outwards), d_mm, in: 'inlet', 'cooler_out',
%                 'cooler_in' and 'sample' on the manifold, 'scavenge', 'chip', 'drain' and
%                 'breather' on the housing (gbd.cad.oil.ports)
%     windows     the openings at the foot of the inner walls
%     drains      the drillings that bring the oil of a closed nose back to the sump: struct
%                 array from, to, d_mm, in, plug (gbd.cad.oil.ports)
%     special     ids of the bearings that get their oil through the outer ring, as their seat
%                 has no liner or no room for its shoulder. Such a ring has to be ordered
%     equipment   struct array id, kind, D, L, at, dir and mounted: 'filter' (with bypass valve
%                 and clogging indicator), 'regulator', 'thermostat', 'sample', 'chip',
%                 'drain', 'breather'; and beside the gearbox, mounted false, 'pump' and 'tank'
%     pump        gbd.cad.oil.envelope('pump'): a unit of its own on the accessory gearbox
%     lines       struct array id, from, to, d_mm: the outer lines between ports, pump, cooler
%                 and tank, whose way depends on the aircraft
%     clamps      the clamps that hold the outer tubes (gbd.cad.oil.clamps), which also gives the
%                 branches the free lengths of these tubes
%     fed         struct array part, label_tr, label_en, how ('jet', 'thrown' or 'none'), jets,
%                 wanted, places, empty, branches: every mesh and bearing and what feeds it.
%                 places counts those of a kind, empty the ones without any jet. A ring mesh
%                 has no jets: it runs on the oil thrown off the sun mesh and the planet
%                 bearings, as in the lubrication calculation
%     clearance   the least distances (gbd.cad.oil.clearances)
%     findings    code, msg_tr, msg_en
%
%   A standard four-point bearing has no way for the oil between the halves of its inner ring.
%   The one fed through the hollow shaft is ordered with slots there (Y.slotted). Where the
%   input shaft cannot bear the holes, its bearing is fed from the side like the others.
%
%   The crowned splines of the coupling between the last carrier and the propeller shaft get
%   oil too. Their teeth slide as the shaft tilts, and only oil that flows keeps such teeth from
%   fretting: it washes the wear debris away (Aviation spline couplings, a review,
%   encyclopedia.pub/entry/42707). It has to go in at the teeth, as oil that only passes by is
%   thrown off (US 4,281,942). Each joint takes what the lubrication calculator has for a
%   spline. The heat table of the calculator does not list the coupling, so its flow comes on
%   top of Q_jets.
%
%   The oil goes from the tank to the pump, the filter and the cooler, into the manifold and
%   its branches, from the jets to the sump, and back by the scavenge pumps over the chip
%   detectors. The accessory gearbox drives the pump; nothing here turns it.
%   Error gbd:cad:oil:plan for a plan without its housing.

full = struct('down', [0 -1], 'turn', 1, 'sump', false);
if nargin > 2 && ~isempty(opts)
    for f = reshape(fieldnames(opts), 1, [])
        full.(f{1}) = opts.(f{1});
    end
end
if ~all(ismember({'housing_rear', 'housing_front'}, {P.parts.id}))
    error('gbd:cad:oil:plan', '%s', strjoin(gbd.calc.shared.say('cadoil_no_housing'), ' / '));
end
lube = withCoupling(P, lube);
V = bodies(P);
[T, f] = gbd.cad.oil.jets(P, lube, V, full.turn, lube.hollow);
[R, F] = gbd.cad.oil.ports(V, lube, full.down, fallsOf(T));
if full.sump
    Y = struct('short', R.short);
    return
end
[B, M, g, other] = gbd.cad.oil.routes(T, V, lube, R.out, R.bars, barsOf(R.drains));
if ~lube.hollow
    F(end + 1) = gbd.cad.oil.finding('weak_bore');
elseif any(strcmp({g.code}, 'no_room_bore'))
    % no way to the end of the hollow shaft: its bearing is fed from the side like the others
    own = g(strcmp({g.code}, 'no_room_bore'));
    [T, f] = gbd.cad.oil.jets(P, lube, V, full.turn, false);
    [R, F] = gbd.cad.oil.ports(V, lube, full.down, fallsOf(T));
    [B, M, g, other] = gbd.cad.oil.routes(T, V, lube, R.out, R.bars, barsOf(R.drains));
    g = [own, g];
end
F = [F, f];
slotted = {};
if ~isempty(B) && any(~cellfun(@isempty, {B.bore}))
    slotted = {'brg_pinion_qj'};                           % the halves of its inner ring need slots
    q = P.parts(strcmp({P.parts.id}, slotted{1}));
    F(end + 1) = gbd.cad.oil.finding('slotted_ring', {q.name_tr, q.name_en});
end
special = reshape(unique({V.seats([V.seats.liner] == 0).part}, 'stable'), 1, []);

Y = struct('version', 1, 'arch', P.arch, 'down', R.out.dir, 'turn', full.turn, 'branches', B, ...
    'manifold', M, 'ports', R.ports, 'windows', R.windows, 'drains', R.drains, 'special', {special}, 'slotted', {slotted}, 'equipment', [], ...
    'pump', gbd.cad.oil.envelope('pump', lube), 'lines', [], 'clamps', [], 'fed', [], 'clearance', [], 'findings', []);
[R.equipment.mounted] = deal(true);
Y.equipment = R.equipment;
start = Y;
[Y, f] = laidOut(start, V, P, lube, other);
[over, wider] = tooLong(Y, lube);
for round_ = 1:3 * ~isempty(fieldnames(wider))             % a somewhat wider tube may be stiff enough between its clamps
    Z = start;                                             % the best round counts: a wider tube may first press another one onto a longer way
    [Z.branches, Z.manifold, more, other] = gbd.cad.oil.routes(T, V, lube, R.out, R.bars, barsOf(R.drains), wider);
    if numel(Z.branches) ~= numel(Y.branches)
        break
    end
    [Z, h] = laidOut(Z, V, P, lube, @(k, B) again(k, B, Y.branches, wider, other, Z.manifold));
    before = wider;
    [left, wider] = tooLong(Z, lube, before);
    if left < over - 1e-6
        [Y, f, g, over] = deal(Z, h, [g(strcmp({g.code}, 'no_room_bore')), more], left);
    end
    if isequal(wider, before)                              % nothing more to widen
        break
    end
end
F = [F, g, crowded(Y, V), f];
Y.lines = connections(Y, lube);
Y.fed = fed(Y, lube);

dry = Y.fed(arrayfun(@(q) ~strcmp(q.how, 'thrown') && q.jets < q.wanted, Y.fed));
for q = dry
    if q.empty > 0
        F(end + 1) = gbd.cad.oil.finding('no_oil', {q.label_tr, q.label_en}, q.places, q.empty); %#ok<AGROW>
    else
        F(end + 1) = gbd.cad.oil.finding('dry', {q.label_tr, q.label_en}, q.jets, q.wanted); %#ok<AGROW>
    end
end
F = [F, pressure(Y, lube)];
for id = special
    q = P.parts(strcmp({P.parts.id}, id{1}));
    F(end + 1) = gbd.cad.oil.finding('special_ring', {q.name_tr, q.name_en}); %#ok<AGROW>
end
if lube.assumed
    F(end + 1) = gbd.cad.oil.finding('default_inputs');
elseif lube.other_table
    F(end + 1) = gbd.cad.oil.finding('other_table');
end
Y.findings = F;
Y.clearance = gbd.cad.oil.clearances(Y, P);
end

function [Y, f] = laidOut(Y, V, P, lube, other)
% The manifold, the units beside the gearbox and the clamps of tubes whose ways stand; other as
% gbd.cad.oil.clamps takes it.
if isempty(Y.manifold)
    Y = beside(Y, V, lube);
    [Y.clamps, Y.branches, f] = gbd.cad.oil.clamps(Y, V, P, lube);
else
    bare = Y;
    Y = beside(onManifold(bare, lube), V, lube);
    old = Y;
    [Y.clamps, Y.branches, f, was] = gbd.cad.oil.clamps(Y, V, P, lube, other);
    if ~isempty(was)                                       % tubes go another way: the manifold follows
        zs = arrayfun(@(b) b.outer(1, 3), Y.branches);
        bare.branches = rmfield(Y.branches, {'spans_mm', 'span_mm'});
        [bare.manifold.z0, bare.manifold.at(3)] = deal(min(zs) - bare.manifold.W / 2);
        bare.manifold.z1 = max(zs) + bare.manifold.W / 2;
        Y = beside(onManifold(bare, lube), V, lube);
        [Y.clamps, Y.branches, f] = gbd.cad.oil.clamps(Y, V, P, lube);
        over = arrayfun(@(b) max(max(b.spans_mm) / b.span_mm - 1, 0), Y.branches);
        if sum(over) > was
            Y = old;
            [Y.clamps, Y.branches, f] = gbd.cad.oil.clamps(Y, V, P, lube);
        end
    end
end
end

function next = again(k, B, old, wider, other, M)
% The ways of tube k for gbd.cad.oil.clamps after some tubes, those in wider, have grown: first the
% one it had before, where that still is free and begins at a side of the manifold M, which a wider
% tube may have moved. A tube that no way could hold gets no further one while its old way stands.
old = old(strcmp({old.id}, B(k).id));
sides = M.at(1:2) + [1; -1] * M.W / 2 * M.t;
stands = min(vecnorm(sides - old.outer(1, 1:2), 2, 2)) < 1e-6;
hopeless = stands && max([old.spans_mm, 0]) > old.span_mm + 1e-6 && ~isfield(wider, old.id);
[given, more] = deal(isfield(wider, old.id), []);
next = @step;

    function way = step()
        way = [];
        if ~given
            given = true;
            if norm(old.outer(end, :) - B(k).outer(end, :)) < 1e-6 && stands && isFree()
                way = old.outer;
                return
            end
        end
        if hopeless
            return
        end
        if isempty(more)
            more = other(k, B);
        end
        way = more();
    end

    function ok = isFree()
        bars = zeros(0, 7);
        for b = B([1:k - 1, k + 1:end])
            bars = [bars; b.outer(1:end - 1, :), b.outer(2:end, :), repmat(b.tube_mm / 2, size(b.outer, 1) - 1, 1)]; %#ok<AGROW>
        end
        ok = true;
        for i = 1:size(old.outer, 1) - 1
            ok = ok && all(barGap(old.outer(i, :), old.outer(i + 1, :), old.tube_mm / 2, bars) >= gbd.cad.oil.size('tube_gap'));
        end
    end
end

function [over, wider] = tooLong(Y, lube, wider)
% By which part the free lengths of the tubes are too long, all together, and how many mm wider a
% tube has to be to be stiff enough for its longest one, outside between its clamps or inside.
% wider holds what the tubes of Y have got before and leaves out a tube that would grow beyond MOST
% times its diameter.
MOST = 1.6;                                                % app assumption
over = 0;
if nargin < 3
    wider = struct();
end
had = wider;
f_need = gbd.cad.oil.size('tube_margin') * lube.n_max / 60;
for b = Y.branches
    free = {max([b.spans_mm, 0]), false; b.free_mm(1), false; b.free_mm(2), true};
    got = 0;
    if isfield(had, b.id)
        got = had.(b.id);
    end
    for k = 1:3
        most = gbd.cad.oil.span(b.tube_mm, b.bore_mm, free{k, 2}, lube.jet.rho, f_need);
        if ~(free{k, 1} > most + 1e-6)
            continue
        end
        over = over + free{k, 1} / most - 1;
        for more = 1:floor(MOST * (b.tube_mm - got)) - b.tube_mm
            if gbd.cad.oil.span(b.tube_mm + more, b.bore_mm + more, free{k, 2}, lube.jet.rho, f_need) >= free{k, 1}
                if isfield(wider, b.id)
                    wider.(b.id) = max(got + more, wider.(b.id));
                else
                    wider.(b.id) = got + more;
                end
                break
            end
        end
    end
end
end

function F = pressure(Y, lube)
% Whether the pump holds the pressure of the jets at full speed with hot oil, by the circuit of
% these branches. The regulating valve holds 150 kPa above the pressure of the jets, for the
% filter, the tubes and the drillings, as in gbd.calc.lube.circuit (assumption of the app).
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
if isempty(Y.branches)
    return
end
op = struct('Q_pump', lube.Q_pump, 'p_set', lube.in.dpjet_kPa + 150, 'oil', char(lube.in.lube_oil), 'T_C', lube.in.Tin_C);
S = gbd.calc.lube.circuit(Y.branches, op);
[share, k] = min(S.jets.Q ./ S.jets.need);
if share < 1 - 1e-3
    b = Y.branches(strcmp({Y.branches.id}, S.jets.branch(k)));
    key = b.jets(S.jets.jet(k)).serves;
    if startsWith(b.id, 'carrier') && ~isempty(regexp(key, '^stage\d$', 'once'))
        key = [key '_brg'];
    end
    F = gbd.cad.oil.finding('pump_short', round(S.p_manifold), op.p_set, gbd.cad.oil.label(key), floor(100 * share));
end
end

function Y = onManifold(Y, lube)
% The manifold's section, its outlets and what is bolted to its outer face.
GAP = 8;                                   % mm between two things on it
M = Y.manifold;
w = gbd.cad.rule('housing_wall');
dm = M.d_main;
M.inner = -dm / 2 - w;
M.raw = dm + w;
M.outer = M.raw + dm / 2 + w;
M.H = M.outer - M.inner;
for k = 1:numel(Y.branches)
    p = Y.branches(k).route(1, :);
    M.outlets(k, :) = [p(3), sign((p(1:2) - M.at(1:2)) * M.t.'), Y.branches(k).bore_mm];
end
face = @(z) [M.at(1:2) + M.outer * M.n, z];
up = [M.n, 0];
z = M.z0 + GAP;
% filter: raw oil in, filtered oil out into the second part of the upper gallery
E = gbd.cad.oil.envelope('filter');
z = z + E.D / 2;
add('filter', E, z);
M.tops = [z - E.D / 4, dm, 1; z + E.D / 4, dm, 1];
M.split = z;                               % a plug parts the upper gallery here
z = z + E.D / 2 + GAP + dm / 2;
Y.ports(end + 1) = port('cooler_out', face(z), up, dm);
M.tops(end + 1, :) = [z, dm, 1];
M.raw_end = z;
z = apart(z + dm + GAP, dm);
Y.ports(end + 1) = port('cooler_in', face(z), up, dm);
M.tops(end + 1, :) = [z, dm, 0];
z = z + dm / 2;
for kind = {'thermostat', 'regulator', 'sample'}
    E = gbd.cad.oil.envelope(kind{1});
    d = min(dm, E.D / 2);
    if strcmp(kind{1}, 'sample')
        d = E.D / 4;
    end
    z = apart(z + GAP + E.D / 2, d);
    add(kind{1}, E, z);
    if strcmp(kind{1}, 'sample')
        Y.ports(end + 1) = port('sample', face(z), up, d);
    end
    M.tops(end + 1, :) = [z, d, 0];
    z = z + E.D / 2;
end
M.z1 = max(M.z1, z + GAP);
Y.ports(end + 1) = port('inlet', [M.at(1:2) + M.raw * M.n, M.z0], [0 0 -1], min(dm, max(lube.in.dp_mm, 5)));
Y.manifold = M;

    function add(kind, E, at)
        % A bought part on the outer face.
        Y.equipment(end + 1) = struct('id', kind, 'kind', kind, 'D', E.D, 'L', E.L, 'at', face(at), 'dir', up, 'mounted', true);
    end

    function z = apart(z, d)
        % The first place from z on where a hole down to the main gallery meets no outlet.
        while any(abs(M.outlets(:, 1) - z) < (M.outlets(:, 3) + d) / 2 + 1)
            z = z + 1;
        end
    end
end

function falls = fallsOf(T)
% Where the oil of the jets falls into the sump: rows [z flow], mm and L/min. The jets of a
% liner have their place as [r z], those of a coupling none yet; they fall at its teeth.
falls = zeros(0, 2);
for t = T
    for j = t.jets
        z = j.at(end);
        if strcmp(t.type, 'liner')
            z = j.at(2);
        elseif isnan(z)
            z = t.data.joint.z1;
        end
        falls(end + 1, :) = [z, j.nom_Lmin]; %#ok<AGROW>
    end
end
end

function lube = withCoupling(P, lube)
% The oil of a design with one more row: the two joints of the coupling to the propeller shaft.
if ~isfield(P.layout, 'coupling') || ~strcmp(P.layout.coupling.type, 'coupling') || lube.jet.Q_spline <= 0
    return
end
p = lube.jet;
p.Q_min = 0;
J = gbd.calc.lube.jets(0, 2, 'spline', p);
lube.items(end + 1) = struct('part', 'coupling', 'kind', 'spline', 'count', 2, 'heat_W', 0, 'need_Lmin', J.need / 2, ...
    'd_side', J.d_side, 'n_side', J.n_side, 'nom_Lmin', pi / 4 * (J.d_side * 1e-3)^2 * J.v * 6e4, 'into', p.into_mesh);
end

function H = barsOf(D)
% Drillings as rows [x1 y1 z1 x2 y2 z2 R].
H = zeros(0, 7);
for d = reshape(D, 1, [])
    H(end + 1, :) = [d.from, d.to, d.d_mm / 2]; %#ok<AGROW>
end
end

function p = port(kind, at, dir, d)
p = struct('id', kind, 'kind', kind, 'at', at, 'dir', dir, 'd_mm', d, 'in', 'oil_manifold');
end

function Y = beside(Y, V, lube)
% The pump and the tank beside the gearbox, on the side away from the manifold.
right = gbd.cad.oil.down(V.shell, [-Y.down(2), Y.down(1)]);
if ~isempty(Y.manifold) && Y.manifold.n * right.dir.' > 0
    right = gbd.cad.oil.down(V.shell, [Y.down(2), -Y.down(1)]);      % the manifold stands there
end
far = gbd.cad.oil.size('apart') + V.flange_w + 60;
E = Y.pump;
at = right.low + (far + E.pad_D / 2) * right.dir;
if all(isfinite(at))
    at = clearOf(at, right.dir, [0, E.L + E.pad_t], E.pad_D / 2);
    Y.equipment(end + 1) = struct('id', 'pump', 'kind', 'pump', 'D', E.pad_D, 'L', E.L + E.pad_t, 'at', [at, 0], ...
        'dir', [0 0 1], 'mounted', false);
end
E = gbd.cad.oil.envelope('tank', lube);
at = right.low + (far + E.D / 2) * right.dir;
if all(isfinite(at))
    at = clearOf(at, right.dir, 1.5 * Y.pump.L + 60 + [0, E.L], E.D / 2);
    Y.equipment(end + 1) = struct('id', 'tank', 'kind', 'tank', 'D', E.D, 'L', E.L, ...
        'at', [at, 1.5 * Y.pump.L + 60], 'dir', [0 0 1], 'mounted', false);
end

    function at = clearOf(at, dir, z, r)
        % Farther out until the accessory gearbox is clear as well.
        apart = gbd.cad.oil.size('apart');
        while prismGap([at, z(1)], [at, z(2)], r, V.keep) < apart
            at = at + 10 * dir;
        end
    end
end

function F = crowded(Y, V)
% A finding for what stands on the manifold or on the housing and runs into the accessory gearbox.
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
if isempty(V.keep)
    return
end
for q = Y.equipment([Y.equipment.mounted])
    if prismGap(q.at + min(q.D, q.L) / 2 * q.dir, q.at + (q.L - min(q.D, q.L) / 2) * q.dir, q.D / 2, V.keep) < 0
        F(end + 1) = gbd.cad.oil.finding('no_room_unit', gbd.calc.shared.say(['cad_part_oil_' q.kind])); %#ok<AGROW>
    end
end
if ~isempty(Y.manifold)
    M = Y.manifold;
    c = M.at(1:2) + M.outer / 2 * M.n;
    if prismGap([c, M.z0], [c, M.z1], M.H / 2, V.keep) < 0
        F(end + 1) = gbd.cad.oil.finding('no_room_unit', gbd.calc.shared.say('cad_part_oil_manifold'));
    end
end
end

function L = connections(Y, lube)
% The lines outside, from which port to which.
out = {Y.ports(strcmp({Y.ports.kind}, 'scavenge')).id};    % the pump has two inlets for them, rear and front
scavenge = [out; strcat('housing.', out); out; repmat({lube.in.dr_mm}, 1, numel(out))].';
for k = 1:numel(out)
    side = {'front', 'rear'};
    scavenge{k, 3} = ['pump.scavenge_' side{1 + (startsWith(out{k}, 'scavenge_rear') || endsWith(out{k}, 'nose_rear'))}];
end
rows = [{
    'suction', 'tank', 'pump.suction', lube.in.ds_mm
    'pressure', 'pump.pressure', 'manifold.inlet', lube.in.dp_mm
    'to_cooler', 'manifold.cooler_out', 'cooler', lube.in.dp_mm
    'from_cooler', 'cooler', 'manifold.cooler_in', lube.in.dp_mm
    }; scavenge; {
    'return', 'pump.return', 'tank', lube.in.dr_mm
    'vent', 'housing.breather', 'overboard', gbd.cad.oil.size('breather_d')}];
L = cell2struct(rows, {'id', 'from', 'to', 'd_mm'}, 2).';
there = [{'inlet', 'cooler_out', 'cooler_in'}, {Y.ports.id}];
L = L(cellfun(@(p) ~startsWith(p, 'housing.') || any(strcmp(p(9:end), there)), {L.from}));
end

function T = fed(Y, lube)
% Every mesh and bearing with the jets that feed it. places counts the meshes or bearings of a
% kind, empty those of them that get no jet at all.
T = struct('part', {}, 'label_tr', {}, 'label_en', {}, 'how', {}, 'jets', {}, 'wanted', {}, 'places', {}, 'empty', {}, ...
    'branches', {});
for item = lube.items
    if strcmp(item.kind, 'none')
        continue
    end
    [n, wet] = deal(0);
    ids = {};
    each = max(sum(item.n_side), 1);
    for b = Y.branches
        here = nnz(strcmp({b.jets.serves}, item.part));
        n = n + here;
        wet = wet + ceil(here / each);
        if here > 0
            ids{end + 1} = b.id; %#ok<AGROW>
        end
    end
    if n > 0 && strcmp(item.kind, 'mesh') && ~endsWith(item.part, '_sp')
        wet = numel(unique(extractBefore(extractAfter(ids, [item.part '_']), '_')));   % the jets of a mesh come one by one
    end
    key = item.part;
    if strcmp(item.kind, 'bearing') && startsWith(key, 'stage')
        key = [key '_brg'];
    end
    name = gbd.cad.oil.label(key);
    how = {'none', 'jet'};
    T(end + 1) = struct('part', item.part, 'label_tr', name{1}, 'label_en', name{2}, 'how', how{1 + (n > 0)}, ...
        'jets', n, 'wanted', item.count * sum(item.n_side), 'places', item.count, 'empty', max(item.count - wet, 0), ...
        'branches', {ids}); %#ok<AGROW>
    if endsWith(key, '_sp')
        name = gbd.cad.oil.label(strrep(key, '_sp', '_pr'));
        T(end + 1) = struct('part', strrep(key, '_sp', '_pr'), 'label_tr', name{1}, 'label_en', name{2}, ...
            'how', 'thrown', 'jets', 0, 'wanted', 0, 'places', item.count, 'empty', 0, 'branches', {ids}); %#ok<AGROW>
    end
end
end
