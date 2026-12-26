function r = warmHousing(H, parts, opt)
%WARMHOUSING The temperature field of a housing, its free expansion and what that does to its seats.
%   r = gbd.calc.housingtherm.warmHousing(H, parts, opt)
%     H, parts  the housing and its cast parts, as gbd.calc.housingfea.readHousing gives them
%     opt       h (element size), k [W/(m·K)], alpha [1/K], E [MPa], nu, T0 [°C]; Tin, hin and
%               Tout, hout: temperature [°C] and heat transfer coefficient [W/(m²·K)] of the oil
%               inside and the air outside; Q, the heat into each seat of H [W]; pde, true to
%               take the matrices of the Partial Differential Equation Toolbox on the same mesh
%   Two finite element solutions on one mesh of quadratic tetrahedra (gbd.calc.housingfea.
%   solidMesh), of the half x >= 0: gbd.calc.housingtherm.conduct and expand. The housing is as
%   large as drawn at T0 and free to grow; the engine that holds it grows too and is left out.
%   A face that looks into the housing, one whose outer side lies within the middle of the shell, of
%   a nose and of the end walls, is wetted by the oil, any other by the air; the bores of the seats
%   take the heat of their bearing and no film.
%   r has the fields
%     mesh, T (of the nodes), u (3N x 1), stress (von Mises at the corners)
%     films, heats   what cools and warms this half, as conduct takes it: the faces of mesh.F with h and
%               T of the oil (1) and of the air (2), and those of each bore with the heat Q into it
%     balance   of the heat [-]; Qair, Qoil what leaves to each [W] of the whole housing
%     Tmean     by volume; seatT   mean temperature of each bore; NaN for a hole
%     q         6 x S, displacement [mm] and rotation [rad] of each seat about the middle of its bore
%     grow      growth of the diameter of each bore [mm], mean round it
%     oval      largest less smallest diameter of the bore that the shapes cos 2θ and sin 2θ give [mm]

seats = H.seats;
S = numel(seats);
bearing = ~ismember({seats.role}, {'pass', 'relief'});       % those with a bearing or a ring
% the mesh of gbd.calc.housingfea.housingFea: planes where each bearing begins and ends. A quarter
% of a circle has six sides: with three the growth of the seats differs by 10 % between the two
% meshes of the check in a housing with many small seats, with six by 0.3 %
place = arrayfun(@(s) struct('name', 'Seat', 'type', 'Pocket', 'args', struct('outline', [], ...
    'circles', [s.x, s.y, s.D], 'z0', s.z0, 'z1', s.z0 + s.B)), seats(bearing));
m = gbd.calc.housingfea.solidMesh(struct('features', [{parts.features}, {place}]), opt.h, ...
    min([structfun(@(x) x, H.thick); 3 * gbd.cad.rule('running_clearance')]), 1, 6);
n = size(m.X, 2);

% ---- the surfaces
taken = false(1, size(m.F, 2));
bore = cell(1, S);
for i = 1:S
    if seats(i).x < -1e-6 || ~bearing(i)
        continue
    end
    bore{i} = boreOf(m, seats(i));
    taken(bore{i}) = true;
end
F = double(m.F(1:3, :));
c = (m.X(:, F(1, :)) + m.X(:, F(2, :)) + m.X(:, F(3, :))) / 3;
normal = cross(m.X(:, F(2, :)) - m.X(:, F(1, :)), m.X(:, F(3, :)) - m.X(:, F(1, :)));
c = c + 0.5 * normal ./ vecnorm(normal);
% the middle of each wall parts inside and outside: the sides of a polygon stand up to a quarter of
% the thinnest wall beside the circle of the drawing, and a face of it must not change its side
t = H.thick;
ends = [t.rear, t.front];                            % the walls at both ends; a nose ends in one of its own
ends([H.back, H.nose] > 0) = t.nose;
P = gbd.calc.housingfea.outlinePoints(H.outline - [0 0 t.shell]);
inside = inpolygon(abs(c(1, :)), c(2, :), P(:, 1), P(:, 2)) & c(3, :) > t.rear / 2 & c(3, :) < H.L - t.front / 2 ...
    | hypot(c(1, :), c(2, :)) < (H.nose_d + t.nose) / 2 & c(3, :) > ends(1) / 2 - H.back ...
    & c(3, :) < H.L + H.nose - ends(2) / 2;
films = struct('faces', {find(inside & ~taken), find(~inside & ~taken)}, 'h', {opt.hin, opt.hout}, 'T', {opt.Tin, opt.Tout});
heats = struct('faces', {}, 'Q', {});
for i = 1:S
    if ~isempty(bore{i})
        half = 1 + (abs(seats(i).x) <= 1e-6);
        heats(end + 1) = struct('faces', bore{i}, 'Q', opt.Q(i) / half); %#ok<AGROW>
    end
end

% ---- the two solutions
if opt.pde
    [K_T, K] = toolboxMatrices(m, opt);
else
    K_T = gbd.calc.housingtherm.conduction(m, opt.k);
    K = gbd.calc.housingfea.matrices(m.X, m.E, struct('E', opt.E, 'nu', opt.nu, 'rho', 1));
end
heat = gbd.calc.housingtherm.conduct(m, opt.k, films, heats, K_T);
u = gbd.calc.housingtherm.expand(m, K, heat.T, struct('E', opt.E, 'nu', opt.nu, 'alpha', opt.alpha), opt.T0);
stress = gbd.calc.housingfea.stresses(m, u, opt.E, opt.nu);    % an even pressure of the heat leaves von Mises as it is

[~, V] = gbd.calc.housingfea.gradients(m.X, m.E);
mean10 = [-ones(1, 4) / 20, ones(1, 6) / 5];         % ∫ N_a dV / V
r = struct('mesh', m, 'films', {films}, 'heats', {heats}, 'T', heat.T, 'u', u, 'stress', stress(:, 7), ...
    'balance', heat.balance, 'Qoil', 2 * heat.Q(1), ...
    'Qair', 2 * heat.Q(2), 'Tmean', mean10 * reshape(heat.T(double(m.E(:))), 10, []) * V / sum(V), ...
    'seatT', nan(1, S), 'q', nan(6, S), 'grow', nan(1, S), 'oval', nan(1, S));

% ---- the seats
mirror = [-1 1 1 1 -1 -1];
for i = find(bearing)
    j = i;
    turn = ones(1, 6);
    if seats(i).x < -1e-6                            % its mirror image stands on the half
        j = find(abs([seats.x] + seats(i).x) < 1e-6 & abs([seats.y] - seats(i).y) < 1e-6 ...
            & abs([seats.z0] - seats(i).z0) < 1e-6 & abs([seats.D] - seats(i).D) < 1e-6, 1);
        turn = mirror;
    end
    faces = m.F(:, bore{j});
    s = seats(j);
    [W, A, R] = gbd.calc.housingfea.coupling(m.X, faces, [s.x; s.y; s.z0 + s.B / 2]);
    motion = W.' * u;
    if abs(s.x) <= 1e-6
        A = A + diag(mirror) * A * diag(mirror);
        motion = motion + mirror.' .* motion;
    end
    q = A \ motion;
    r.q(:, i) = turn.' .* q;
    % what is left of the motion of the bore when it has moved and turned as a whole
    moved = q(1:3) + cross(repmat(q(4:6), 1, n), m.X - [s.x; s.y; s.z0 + s.B / 2]);
    own = u - reshape(moved.', [], 1);
    area = full(sum(W(1:n, 1)));
    r.grow(i) = 2 * full(R(:, 1).' * own) / area;
    wave = 2 * full(R(:, 4:5).' * own) / area;
    if abs(s.x) <= 1e-6
        wave(2) = 0;                                 % the other half of the bore takes sin 2θ away
    end
    r.oval(i) = 4 * norm(wave);
    p = @(k) m.X(:, faces(k, :));
    a = vecnorm(cross(p(2) - p(1), p(3) - p(1)));
    mid = sum(reshape(heat.T(double(faces(4:6, :))), 3, []), 1) / 3;   % ∫ T dA over a flat quadratic triangle
    r.seatT(i) = sum(a .* mid) / sum(a);
end
end

function on = boreOf(m, s)
% The faces of the mesh on the bore of the seat s, at least one.
on = find(gbd.calc.housingfea.seatFaces(m, s));
if isempty(on)
    error('gbd:calc:housingtherm:seat', 'A seat of the housing has no surface.');
end
end

function [K_T, K] = toolboxMatrices(m, opt)
% The matrices of the Partial Differential Equation Toolbox on the same mesh, with its own
% node and element order given back.
flow = createpde(1);
geometryFromMesh(flow, m.X, double(m.E));
specifyCoefficients(flow, 'm', 0, 'd', 0, 'c', 1e-3 * opt.k, 'a', 0, 'f', 0);
K_T = assembleFEMatrices(flow, 'K').K;
solid = createpde('structural', 'static-solid');
geometryFromMesh(solid, m.X, double(m.E));
structuralProperties(solid, 'YoungsModulus', opt.E, 'PoissonsRatio', opt.nu);
K = assembleFEMatrices(solid, 'K').K;
end
