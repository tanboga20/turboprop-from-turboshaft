function T = heat(res)
%HEAT The warm housing of a design with the app's own results, for a check in ANSYS.
%   T = gbd.ansys.heat(res): res a gbd.run result with a design (M0 to M4). The housing is that of the page on its
%   thermal deformation (gbd.calc.housingtherm.compute) with the values the design gives it (designSets there), on the
%   finer of the two meshes of that page, whatever its size. [] when the page cannot solve it.
%
%   Lengths in mm, temperatures in °C, heat in W, stresses in MPa, in the frame of the CAD plan. The housing is alike on
%   both sides of the plane x = 0, so the mesh is that of the half x >= 0. T has the fields
%     label_tr, label_en   the running condition
%     given      struct array: name_tr, name_en, value and unit of each number the page works with, as it names them
%     k, alpha, E, nu, T0  of the casting [W/(m K)], [1/K], [MPa], [-], and the temperature at which it has its size [°C]
%     X, n_corner, T       the mesh, as in gbd.ansys.model
%     held       2xP, a node and the direction (1 x, 2 y, 3 z) in which it does not move: just enough that the housing
%                stays in its place and grows freely
%     films      the oil inside (1) and the air outside (2): struct array: h [W/(m² K)], T, and faces, 2xF, the element
%                and the number of its face, as ANSYS counts them (SOLID87)
%     other      1x2, a low and a high value of h of the oil (gbd.therm.coef), as the page has only its middle value
%     seats      those of the half with a bearing or a ring: struct array: part, role, x, y, z0, z (the middle), D, B; Q, the heat into the whole
%                seat [W]; flux [W/m²]; faces, as those of the films; nodes, and W, 22 x numel(nodes), the weights whose
%                sum over the nodes gives: (1) the mean temperature, (2:19) the motion, as G of gbd.ansys.model, and
%                (20:22) the growth of the diameter from the displacement in x, y and z
%     shape      what tells the inside of the housing from its outside, for another mesh: outline, 2xP, the middle of
%                the shell, shell, the range [z1 z2] in which it stands, nose, the radius of the middle of the nose, and
%                [z1 z2] of the noses
%     mean, most, least    temperatures of the housing, 1x3: with h as the page has it, the low and the high value
%     warm       3xS, the temperature of each seat, in the same order
%     q          6xS, the motions of the seats [mm, rad], and grow, 1xS, the growth of their diameters [mm]
%     read, stress, at, allowed   the corners at which the stress counts, the highest von Mises stress there, its node
%                and the limit of the page
%     points     3xK, places among them at which the stress is read on another mesh (spread)

T = [];
sets = gbd.calc.housingtherm.designSets(res);
if isempty(sets)
    return
end
P = gbd.calc.housingtherm.spec();
in = gbd.calc.defaults(P);
for f = reshape(fieldnames(sets(1).values), 1, [])
    in.(f{1}) = sets(1).values.(f{1});
end
out = gbd.calc.housingtherm.compute(in);
if ~isfield(out, 'solution')
    return
end
own = out.solution();
[H, A] = deal(own.H, own.A);
m = A.mesh;
n = size(m.X, 2);

given = {'Tin_C', 'hin', 'Tair_C', 'hout', 'k_WmK', 'alpha_1K', 'E_MPa', 'nu', 'T0_C'};
given = cellfun(@(id) P.inputs(strcmp({P.inputs.id}, id)), given);
T = struct('label_tr', sets(1).label_tr, 'label_en', sets(1).label_en, 'given', struct('name_tr', {given.label_tr}, ...
    'name_en', {given.label_en}, 'value', cellfun(@(id) {in.(id)}, {given.id}), 'unit', {given.unit}), ...
    'k', in.k_WmK, 'alpha', in.alpha_1K, 'E', in.E_MPa, 'nu', in.nu, 'T0', in.T0_C, 'X', m.X, 'n_corner', m.n_corner);
T.T = double(m.E);
p = @(j) m.X(:, T.T(j, :));
if dot(cross(p(2) - p(1), p(3) - p(1)), p(4) - p(1)) < 0
    T.T = T.T([2 1 3 4 5 7 6 9 8 10], :);
end
% the app takes only these nodes out of its equations, so they alone stand still exactly
still = find(A.u == 0).';
T.held = [mod(still - 1, n) + 1; ceil(still / n)];

% ---- the faces: the elements and the number of the face in them
corners = {[2 1 3], [1 2 4], [2 3 4], [3 1 4]};                 % of the faces 1 to 4 of SOLID87
M = size(T.T, 2);
sides = cell2mat(cellfun(@(c) sort(T.T(c, :)), corners, 'UniformOutput', false)).';
numbers = @(faces) sideOf(sort(double(m.F(1:3, faces))).', sides, M);
T.films = struct('h', {A.films.h}, 'T', {A.films.T}, 'faces', arrayfun(@(f) {numbers(f.faces)}, reshape(A.films, 1, [])));
c = gbd.therm.coef('thrown_oil');
T.other = [c.lo, c.hi];

% ---- the seats of the half, and their weights
s = H.seats;
at = find(~ismember({s.role}, {'pass', 'relief'}) & [s.x] >= -1e-6);     % the order of A.heats
T.seats = struct('part', {}, 'role', {}, 'x', {}, 'y', {}, 'z0', {}, 'z', {}, 'D', {}, 'B', {}, 'Q', {}, 'flux', {}, ...
    'faces', {}, 'nodes', {}, 'W', {});
mirror = [-1 1 1 1 -1 -1];
for i = 1:numel(at)
    b = s(at(i));
    faces = double(m.F(:, A.heats(i).faces));
    z = b.z0 + b.B / 2;
    half = abs(b.x) <= 1e-6;                         % the other half of the bore moves as the mirror image of this one
    p = @(j) m.X(:, faces(j, :));
    area = vecnorm(cross(p(2) - p(1), p(3) - p(1))) / 2;
    nodes = unique(faces(:)).';
    warm = accumarray(reshape(faces(4:6, :), [], 1), repelem(area(:) / 3, 3), [n, 1]);      % ∫ N dA / A
    [W, C, R] = gbd.calc.housingfea.coupling(m.X, faces, [b.x; b.y; z]);
    rows = reshape(nodes + [0; n; 2 * n], 1, []);
    W = full(W(rows, :));
    G = W;
    if half
        G = W .* (1 + mirror);
        C = C + diag(mirror) * C * diag(mirror);
    end
    G = C \ G.';                                     % 6 motions x (3 directions of node 1, of node 2, ...)
    % the growth: the mean way outwards, less what the motion as a whole gives of it
    x = m.X(:, nodes) - [b.x; b.y; z];
    o = zeros(1, numel(nodes));
    rigid = [o + 1; o; o; o; o + 1; o; o; o; o + 1; o; -x(3, :); x(2, :); x(3, :); o; -x(1, :); -x(2, :); x(1, :); o];
    rigid = reshape(rigid, 3, 6, []);
    rigid = reshape(permute(rigid, [1 3 2]), [], 6);
    outwards = full(R(rows, 1));
    grow = 2 / sum(area) * (outwards.' - (outwards.' * rigid) * G);
    T.seats(i) = struct('part', b.part, 'role', b.role, 'x', b.x, 'y', b.y, 'z0', b.z0, 'z', z, 'D', b.D, 'B', b.B, ...
        'Q', A.heats(i).Q * (1 + half), 'flux', 1e6 * A.heats(i).Q / sum(area), 'faces', numbers(A.heats(i).faces), ...
        'nodes', nodes, 'W', [warm(nodes).' / sum(area); reshape(permute(reshape(G, 6, 3, []), [2 1 3]), 18, []); reshape(grow, 3, [])]);
end

% ---- inside and outside, as gbd.calc.housingtherm.warmHousing parts them
t = H.thick;
ends = [t.rear, t.front];
ends([H.back, H.nose] > 0) = t.nose;
T.shape = struct('outline', gbd.calc.housingfea.outlinePoints(H.outline - [0 0 t.shell]).', ...
    'shell', [t.rear / 2, H.L - t.front / 2], 'nose', (H.nose_d + t.nose) / 2, ...
    'noses', [ends(1) / 2 - H.back, H.L + H.nose - ends(2) / 2]);

% ---- what the app found; with a low and a high heat transfer of the oil it solves the temperatures alone
T.warm = A.seatT(at);
[T.mean, T.most, T.least] = deal(A.Tmean, max(A.T), min(A.T));
T.q = A.q(:, at);
T.grow = A.grow(at);
[~, V] = gbd.calc.housingfea.gradients(m.X, m.E);
films = A.films;
K = gbd.calc.housingtherm.conduction(m, in.k_WmK);
for j = 1:2
    films(1).h = T.other(j);
    r = gbd.calc.housingtherm.conduct(m, in.k_WmK, films, A.heats, K);
    T.warm(j + 1, :) = arrayfun(@(s) s.W(1, :) * r.T(s.nodes), T.seats);
    T.mean(j + 1) = [-ones(1, 4) / 20, ones(1, 6) / 5] * reshape(r.T(double(m.E(:))), 10, []) * V / sum(V);
    [T.most(j + 1), T.least(j + 1)] = deal(max(r.T), min(r.T));
end
near = gbd.calc.housingfea.reach(H, m);
T.read = find(gbd.calc.housingfea.readable(m, false(1, n), s, near, H));     % as the page
[T.stress, j] = max(A.stress(T.read));
T.at = T.read(j);
T.allowed = in.sigma_MPa;
T.points = spread(m.X(:, T.read), A.stress(T.read), H.thick.shell);
end

function f = sideOf(faces, sides, M)
% The element and the number of the face of each row of three corners.
[found, k] = ismember(faces, sides, 'rows');
if ~all(found)
    error('gbd:ansys:model', 'A face of the mesh belongs to no element.');
end
f = [mod(k.' - 1, M) + 1; ceil(k.' / M)];
end
