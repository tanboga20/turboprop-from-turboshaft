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
%     equipment   struct array id, kind, D, L, at, dir and mounted: 'filter' (with bypass valve
%                 and clogging indicator), 'regulator', 'thermostat', 'sample', 'chip',
%                 'drain', 'breather'; and beside the gearbox, mounted false, 'pump' and 'tank'
%     pump        gbd.cad.oil.envelope('pump'): a unit of its own on the accessory gearbox
%     lines       struct array id, from, to, d_mm: the outer lines between ports, pump, cooler
%                 and tank, whose way depends on the aircraft
%     fed         struct array part, label_tr, label_en, how ('jet', 'thrown' or 'none'), jets,
%                 wanted, branches: every mesh and bearing and what feeds it. A ring mesh
%                 has no jets: it runs on the oil thrown off the sun mesh and the planet
%                 bearings, as in the lubrication calculation
%     clearance   the least distances (gbd.cad.oil.clearances)
%     findings    code, msg_tr, msg_en
%
%   The oil goes from the tank to the pump, the filter and the cooler, into the manifold and
%   its branches, from the jets to the sump, and back by the scavenge pumps over the chip
%   detectors. The accessory gearbox drives the pump; nothing here turns it.
%   Error gbd:cad:oil:plan for a plan without its housing.

full = struct('down', [0 -1], 'turn', 1);
if nargin > 2 && ~isempty(opts)
    for f = reshape(fieldnames(opts), 1, [])
        full.(f{1}) = opts.(f{1});
    end
end
if ~all(ismember({'housing_rear', 'housing_front'}, {P.parts.id}))
    error('gbd:cad:oil:plan', '%s', strjoin(gbd.calc.shared.say('cadoil_no_housing'), ' / '));
end
V = bodies(P);
[R, F] = gbd.cad.oil.ports(V, lube, full.down);
[T, f] = gbd.cad.oil.jets(P, lube, V, full.turn);
F = [F, f];
[B, M, f] = gbd.cad.oil.routes(T, V, lube, R.out, R.bars);
F = [F, f];

Y = struct('version', 1, 'arch', P.arch, 'down', R.out.dir, 'turn', full.turn, 'branches', B, ...
    'manifold', M, 'ports', R.ports, 'windows', R.windows, 'equipment', [], ...
    'pump', gbd.cad.oil.envelope('pump', lube), 'lines', [], 'fed', [], 'clearance', [], 'findings', []);
[R.equipment.mounted] = deal(true);
Y.equipment = R.equipment;
if ~isempty(M)
    Y = onManifold(Y, lube);
end
Y = beside(Y, V, lube);
Y.lines = connections(Y, lube);
Y.fed = fed(Y, lube);

dry = Y.fed(arrayfun(@(q) ~strcmp(q.how, 'thrown') && q.jets < q.wanted, Y.fed));
for q = dry
    F(end + 1) = gbd.cad.oil.finding('dry', {q.label_tr, q.label_en}, q.jets, q.wanted); %#ok<AGROW>
end
if lube.assumed
    F(end + 1) = gbd.cad.oil.finding('default_inputs');
elseif lube.other_table
    F(end + 1) = gbd.cad.oil.finding('other_table');
end
Y.findings = F;
Y.clearance = gbd.cad.oil.clearances(Y, P);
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

function p = port(kind, at, dir, d)
p = struct('id', kind, 'kind', kind, 'at', at, 'dir', dir, 'd_mm', d, 'in', 'oil_manifold');
end

function Y = beside(Y, V, lube)
% The pump and the tank beside the gearbox, on the side away from the manifold.
right = gbd.cad.oil.down(V.shell, [-Y.down(2), Y.down(1)]);
far = gbd.cad.oil.size('apart') + gbd.cad.rule('housing_flange_width') + 60;
E = Y.pump;
at = right.low + (far + E.pad_D / 2) * right.dir;
if all(isfinite(at))
    Y.equipment(end + 1) = struct('id', 'pump', 'kind', 'pump', 'D', E.pad_D, 'L', E.L + E.pad_t, 'at', [at, 0], ...
        'dir', [0 0 1], 'mounted', false);
end
E = gbd.cad.oil.envelope('tank', lube);
at = right.low + (far + E.D / 2) * right.dir;
if all(isfinite(at))
    Y.equipment(end + 1) = struct('id', 'tank', 'kind', 'tank', 'D', E.D, 'L', E.L, ...
        'at', [at, 1.5 * Y.pump.L + 60], 'dir', [0 0 1], 'mounted', false);
end
end

function L = connections(Y, lube)
% The lines outside, from which port to which.
rows = {
    'suction', 'tank', 'pump.suction', lube.in.ds_mm
    'pressure', 'pump.pressure', 'manifold.inlet', lube.in.dp_mm
    'to_cooler', 'manifold.cooler_out', 'cooler', lube.in.dp_mm
    'from_cooler', 'cooler', 'manifold.cooler_in', lube.in.dp_mm
    'scavenge_rear', 'housing.scavenge_rear', 'pump.scavenge_rear', lube.in.dr_mm
    'scavenge_front', 'housing.scavenge_front', 'pump.scavenge_front', lube.in.dr_mm
    'return', 'pump.return', 'tank', lube.in.dr_mm
    'vent', 'housing.breather', 'overboard', gbd.cad.oil.size('breather_d')};
L = cell2struct(rows, {'id', 'from', 'to', 'd_mm'}, 2).';
there = [{'inlet', 'cooler_out', 'cooler_in'}, {Y.ports.id}];
L = L(cellfun(@(p) ~startsWith(p, 'housing.') || any(strcmp(p(9:end), there)), {L.from}));
end

function T = fed(Y, lube)
% Every mesh and bearing with the jets that feed it.
T = struct('part', {}, 'label_tr', {}, 'label_en', {}, 'how', {}, 'jets', {}, 'wanted', {}, 'branches', {});
for item = lube.items
    if strcmp(item.kind, 'none')
        continue
    end
    n = 0;
    ids = {};
    for b = Y.branches
        here = nnz(strcmp({b.jets.serves}, item.part));
        n = n + here;
        if here > 0
            ids{end + 1} = b.id; %#ok<AGROW>
        end
    end
    key = item.part;
    if strcmp(item.kind, 'bearing') && startsWith(key, 'stage')
        key = [key '_brg'];
    end
    name = gbd.cad.oil.label(key);
    how = {'none', 'jet'};
    T(end + 1) = struct('part', item.part, 'label_tr', name{1}, 'label_en', name{2}, 'how', how{1 + (n > 0)}, ...
        'jets', n, 'wanted', item.count * sum(item.n_side), 'branches', {ids}); %#ok<AGROW>
    if endsWith(key, '_sp')
        name = gbd.cad.oil.label(strrep(key, '_sp', '_pr'));
        T(end + 1) = struct('part', strrep(key, '_sp', '_pr'), 'label_tr', name{1}, 'label_en', name{2}, ...
            'how', 'thrown', 'jets', 0, 'wanted', 0, 'branches', {ids}); %#ok<AGROW>
    end
end
end
