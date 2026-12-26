function A = model(res, say)
%MODEL The housing of a design with its loads and the app's own results, for a check in ANSYS.
%   A = gbd.ansys.model(res): res a gbd.run result with a design (M0 to M4); with res.detail its housing has the walls
%   that its page found (gbd.calc.housingfea.withWalls). The housing is solved with the finer of the two meshes of the
%   page (gbd.calc.housingfea.meshPair), held at the rim, under the four load sets of gbd.calc.housingfea.designSets.
%   That takes some minutes. A = gbd.ansys.model(res, say) calls say(share) with the share done, 0 to 1.
%
%   Lengths in mm, forces in N, moments in N mm, stresses in MPa, in the frame of the CAD plan. A has the fields
%     name_tr, name_en   the engine, when the design has one, and the layout
%     arch       the layout, 'M0' to 'M4'; over, how many times the rated torque the limit load has
%     E, nu, rho of the casting [MPa], [-], [t/mm³]; alloy, its grade in the material library
%     X          3xN, the nodes of the whole housing, the corners of the elements first; n_corner of them
%     T          10xM, the elements in the order ANSYS asks for (SOLID187): the corners, then the middles of the edges
%                1-2, 2-3, 1-3, 1-4, 2-4, 3-4
%     held       the numbers of the held nodes; rim, where they lie at z = 0: between the lines rim{1} and rim{2}, 2xP
%     seats      those that carry a load, struct array: part, role, x, y, z0, z (the middle), D, B, nodes and G, 18 x numel(nodes): the motion
%                (u_x, u_y, u_z, w_x, w_y, w_z) of the seat is the sum over its nodes n of
%                G(3 j - 2:3 j, n).' * (the displacement of the node), j the number of the motion; share, the area of the
%                seat that belongs to each node [mm²]
%     zones      where the stress is read: struct array, one for each zone of gbd.calc.housingfea.zoneNames that has
%                nodes to read: id, number, wall [mm], reach [mm], how far from the corners it is read, nodes, and
%                points, 3xP, at most 400 of these places spread over the zone, those with the highest stress first:
%                there it is read in another mesh of the same housing
%     sets       1x4 struct array: label_tr, label_en, load 4xS [Fx; Fy; Fz; Mz] on the housing, F 3xN, the forces on
%                the nodes, shaft 3xN, the share of the bearings of the propeller shaft in them, seat 6xS, the motions of the seats, u_max, peak, the highest stress in each of the zones,
%                at, the node that has it, allowed, the stress there at which the zone just holds, total, the force and
%                the moment about the origin of all loads together, and given, what the set holds: the factor on the
%                torque and on the weight, the moment of the propeller [Nm] and its thrust [N]
%     heat       the warm housing (gbd.ansys.heat), [] when the app cannot solve it
%     prop       the propeller shaft with its propeller (gbd.ansys.propeller), [] when the design has no data for it
%   Error gbd:ansys:model when the design has no housing the app can solve.

if nargin < 2
    say = @(share) [];
end
say(0);
P = gbd.calc.housingfea.spec();
sets = gbd.calc.housingfea.designSets(res);
if isempty(sets)
    error('gbd:ansys:model', 'No design.');
end
K = numel(sets);
[r, in] = deal(cell(1, K));
for k = 1:K
    in{k} = gbd.calc.defaults(P);
    for f = reshape(fieldnames(sets(k).values), 1, [])
        in{k}.(f{1}) = sets(k).values.(f{1});
    end
    r{k} = gbd.calc.housingfea.readHousing(in{k});
    if isempty(r{k}.H)
        error('gbd:ansys:model', '%s', strjoin(string({r{k}.faults.msg_en}), ' '));
    end
end
H = r{1}.H;

% ---- the solution for unit loads; the sets only combine it
more = false(6, numel(H.seats));
for k = 1:K
    more([1 2 3 6], :) = more([1 2 3 6], :) | vertcat(r{k}.H.seats.F).' ~= 0;
end
[seats, at, o] = gbd.calc.housingfea.modelOf(r{1}, in{1}, 0, more);
o.supports = {'rim'};
pair = gbd.calc.housingfea.meshPair();
o.h = min(pair) * gbd.calc.housingfea.elementSize(H);
R = gbd.calc.housingfea.solvedWith(r{1}.parts, seats, o);
say(0.4);
m = R.mesh;
c = R.case;
[near, R.zone] = gbd.calc.housingfea.reach(H, m);
R.on = gbd.calc.housingfea.readable(m, c.held, seats, near, H);
[M, left, right] = wholeOf(m);
N = size(M.X, 2);

name = names(res);
A = struct('name_tr', name{1}, 'name_en', name{2}, 'arch', char(res.arch), 'over', res.R.in.K_over, 'E', o.E, 'nu', o.nu, 'rho', o.rho, ...
    'alloy', gbd.calc.housingfea.alloyOf(res), 'X', M.X, 'n_corner', M.n_corner, 'T', M.E, ...
    'held', unique([right(c.held), left(c.held)]));
A.rim = {gbd.calc.housingfea.outlinePoints(H.outline - [0 0 2 * H.wall]).', ...
    gbd.calc.housingfea.outlinePoints(H.outline).'};

% ---- the seats: how a force on one is spread over its nodes, and how its motion is read
S = numel(seats);
[W, B, press] = deal(cell(1, S));
A.seats = struct('part', {}, 'role', {}, 'x', {}, 'y', {}, 'z0', {}, 'z', {}, 'D', {}, 'B', {}, 'nodes', {}, 'G', {}, 'share', {});
for i = 1:S
    s = seats(i);
    middle = s.z0 + s.B / 2;
    faces = M.F(:, gbd.calc.housingfea.seatFaces(M, s));
    [W{i}, B{i}, press{i}] = gbd.calc.housingfea.coupling(M.X, faces, [s.x; s.y; middle]);
    press{i} = press{i} * (2 / full(sum(press{i}(1:N, 2))));      % cos θ/2 has the resultant 1 (bearingPressure)
    nodes = unique(faces(:)).';
    rows = reshape(nodes + [0; N; 2 * N], 1, []);
    G = B{i} \ full(W{i}(rows, :)).';                             % 6 motions x (3 directions of node 1, of node 2, ...)
    G = reshape(permute(reshape(G, 6, 3, []), [2 1 3]), 18, []);
    A.seats(i) = struct('part', s.part, 'role', s.role, 'x', s.x, 'y', s.y, 'z0', s.z0, 'z', middle, 'D', s.D, 'B', s.B, ...
        'nodes', nodes, 'G', G, 'share', full(W{i}(nodes, 1)).');
end

% ---- where the stress is read
on = false(1, M.n_corner);
on([right(R.on), left(R.on)]) = true;
zone = zeros(1, M.n_corner);
[zone(left(1:m.n_corner)), zone(right(1:m.n_corner))] = deal(R.zone);
zones = gbd.calc.housingfea.zoneNames();
walls = gbd.calc.housingfea.zoneWalls(H);
A.zones = struct('id', {}, 'number', {}, 'wall', {}, 'reach', {}, 'nodes', {}, 'points', {});
for z = 1:numel(zones)
    nodes = find(on & zone == z);
    if ~isempty(nodes)
        reach = walls(z);
        if strcmp(zones{z}, 'rib')
            reach = gbd.calc.housingfea.ribRead(H);
        end
        A.zones(end + 1) = struct('id', zones{z}, 'number', z, 'wall', walls(z), 'reach', reach, 'nodes', nodes, ...
            'points', []);
    end
end

% ---- what each load set does
highest = zeros(1, M.n_corner);
A.sets = struct('label_tr', {}, 'label_en', {}, 'load', {}, 'F', {}, 'shaft', {}, 'seat', {}, 'u_max', {}, 'peak', {}, 'at', {}, ...
    'allowed', {}, 'total', {}, 'given', {});
d = res.R.in;
given = [1, 1, d.M_1P, max(d.thrust_spectrum(:, 2)); d.K_over, d.nz_gyro, gbd.arch.layout.limitMoment(d), d.thrust];
given = given([1 2 1 2], :) .* [1 1 1 1; 1 1 1 1; 1 1 -1 1; 1 1 -1 1];
for k = 1:K
    say(0.4 + 0.2 * k / K);
    own = r{k}.H.seats(at);
    Q = zeros(6, S);
    Q([1 2 3 6], :) = vertcat(own.F).' .* [1; 1; 1; 1000];
    Z = gbd.calc.housingfea.respond(R, Q, r{k}.H, at, r{k}.pair, []);
    [f, q, f_shaft] = loadsOn(Q, own, c, W, B, press);
    f = reshape(f, N, 3).';
    U = zeros(3, N);
    U(:, left) = [-1; 1; 1] .* reshape(Z.U{2}, [], 3).';
    U(:, right) = reshape(Z.U{1}, [], 3).';
    stress = zeros(1, M.n_corner);
    corner = 1:m.n_corner;
    stress(left(corner)) = Z.stress{2};
    stress(right(corner)) = max(stress(right(corner)) .* (left(corner) == right(corner)), Z.stress{1}.');
    highest = max(highest, stress);
    holds = gbd.calc.housingfea.strengthOf(H, Z.peak, in{k});
    part = min(holds.yield, holds.rupture);
    if mod(k, 2) == 1
        part = min(part, holds.fatigue);
    end
    [peak, node, allowed] = deal(zeros(1, numel(A.zones)));
    for z = 1:numel(A.zones)
        [peak(z), j] = max(stress(A.zones(z).nodes));
        node(z) = A.zones(z).nodes(j);
        allowed(z) = Z.peak(A.zones(z).number) * part(A.zones(z).number);
    end
    A.sets(k) = struct('label_tr', sets(k).label_tr, 'label_en', sets(k).label_en, 'load', Q([1 2 3 6], :), 'F', f, ...
        'shaft', reshape(f_shaft, N, 3).', 'seat', q, 'u_max', max(vecnorm(U)), 'peak', peak, 'at', node, 'allowed', allowed, ...
        'total', [sum(f, 2); sum(cross(M.X, f), 2)], 'given', given(k, :));
end

% ---- only the seats that carry a load: beside a bearing the steel liner has a seat of its own, without one
carries = any(any(cat(3, A.sets.load) ~= 0, 1), 3);
A.seats = A.seats(carries);
for k = 1:K
    A.sets(k).load = A.sets(k).load(:, carries);
    A.sets(k).seat = A.sets(k).seat(:, carries);
end
for z = 1:numel(A.zones)
    nodes = A.zones(z).nodes;
    A.zones(z).points = spread(M.X(:, nodes), highest(nodes), A.zones(z).wall);
end
A.heat = gbd.ansys.heat(res);
A.prop = gbd.ansys.propeller(res, A);
say(1);
end

function t = names(res)
langs = {'tr', 'en'};
t = cell(1, 2);
for j = 1:2
    t{j} = sprintf(gbd.ui.str('ansyspack_layout', langs{j}), char(res.arch));
    if isfield(res, 'params') && isfield(res.params, 'engine_id')
        t{j} = [gbd.ui.choiceName('engine_id', char(res.params.engine_id), langs{j}) ', ' t{j}];
    end
end
end

function [f, q, f_shaft] = loadsOn(Q, own, c, W, B, press)
% The forces on the nodes and the motions of the seats for the loads Q, as gbd.calc.housingfea.respond takes them: a roller
% bearing presses on the loaded half of its seat, and the steel rings in the seat keep a part of that. f_shaft is the share of the
% bearings of the propeller shaft in f.
S = size(Q, 2);
[a, g] = deal(zeros(9, S));
for i = find(strcmp({own.role}, 'roller'))
    a(:, i) = gbd.calc.housingfea.bearingPressure(Q(1, i), Q(2, i));
    Q(1:2, i) = 0;
    g(:, i) = gbd.calc.housingfea.ringHelp(own(i));
end
C = c.C;
C(isnan(C)) = 0;
if any(g, 'all')
    a(:) = (eye(9 * S) + g(:) .* c.Cw) \ (a(:) - g(:) .* (c.Cp.' * Q(:)));
end
q = reshape(C * Q(:) + c.Cp * a(:), 6, []);
[f, f_shaft] = deal(zeros(size(W{1}, 1), 1));
for i = 1:S
    one = W{i} * (B{i} \ Q(:, i)) + press{i} * a(:, i);
    f = f + one;
    if strcmp(own(i).part, 'prop') && any(strcmp(own(i).role, {'roller', 'qj'}))
        f_shaft = f_shaft + one;
    end
end
[f, f_shaft] = deal(full(f), full(f_shaft));
end

function [M, left, right] = wholeOf(m)
% The whole housing from its half x >= 0. left(n) and right(n) are the numbers of node n and of its mirror image in it.
n = size(m.X, 2);
flat = m.X(1, :) < 1e-9;
corner = (1:n) <= m.n_corner;
[right, left] = deal(zeros(1, n));
count = 0;
for part = {find(corner), find(~corner)}
    right(part{1}) = count + (1:numel(part{1}));
    count = count + numel(part{1});
    twin = part{1}(~flat(part{1}));
    left(twin) = count + (1:numel(twin));
    count = count + numel(twin);
    if part{1}(1) == 1
        M.n_corner = count;
    end
end
left(flat) = right(flat);
M.X = zeros(3, count);
M.X(:, left) = [-1; 1; 1] .* m.X;
M.X(:, right) = m.X;
M.X(1, right(flat)) = 0;
E = double(m.E);
F = double(m.F);
turn = [2 1 3 4 5 7 6 9 8 10];                       % the same element with its corners the other way round
M.E = [right(E), left(E(turn, :))];
M.F = [right(F), left(F([1 3 2 6 5 4], :))];
p = @(j) M.X(:, M.E(j, :));
if dot(cross(p(2) - p(1), p(3) - p(1)), p(4) - p(1)) < 0
    M.E = M.E(turn, :);
end
[M.moved, M.merged] = deal(m.moved, m.merged);
end
