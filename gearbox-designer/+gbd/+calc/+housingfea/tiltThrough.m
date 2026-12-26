function r = tiltThrough(J, G, P)
%TILTTHROUGH The tilt a gear or a planet carrier takes behind its coupling, and that of its planets.
%   r = gbd.calc.housingfea.tiltThrough(J, G) for the float, the gear or the carrier that the
%   coupling lets tilt. Angles are pairs [in the plane x-z, in y-z] in rad, the slope of an
%   axis along z; lengths in mm.
%     J   the joints of the coupling: T, the torque [N m]; mu, the coefficient of friction of
%         crowned splines; or k, the stiffness of one flexible diaphragm against tilt
%         [N m/rad], which then counts in place of the friction (NaN or left out for splines).
%         shaft, the slope of the shaft; and for a coupling with two joints arm, the distance
%         between them, reach, from the middle of the teeth of the float to its joint, and
%         side, the displacement of the shaft across the axis at the other joint. The slopes
%         and side are those relative to the part the float meshes with, reach and arm count
%         positive from the teeth towards the shaft. arm is NaN for one joint in the middle of
%         the teeth. turning [false]: see below
%     G   struct array of the meshes of the float: w [N/mm], c [N/(mm µm)], width, n, how many
%         such meshes stand round it, dir [deg], the direction of the tooth force, NaN for the n
%         planets of a carrier, slope, that of the mating part relative to the same one, NaN
%         for a sun without bearings, which tilts as its planets leave it, and crown [µm],
%         that of the teeth (0 when left out). With own [µm] and over the teeth have run in
%         (gbd.calc.housingfea.runIn): worn to the tilt they hold less against it
%   r = gbd.calc.housingfea.tiltThrough(J, G, P) with planets that can tilt on their carrier.
%   The last mesh in G is the one with the ring, one before it that with the sun. Fields of P
%   (gbd.calc.housingfea.planetMount):
%     k       how stiffly the bearing and the pin hold a planet upright on the carrier [N m/rad]:
%             in the plane of the load on the pin and across it
%     M       the friction of a self-aligning bearing against tilting [N m]
%     alpha   the pressure angle [deg]
%   Without P the planets stand rigidly on the carrier.
%
%   The teeth of a loaded spline slide along the axis when the shaft tilts. Friction holds
%   against it with μ F_n on every tooth, whatever the angle (Rivin, Power Transmission
%   Engineering, October 2008, (1): the force does not depend on the misalignment). Over the
%   round this adds up to the moment M = (2/π) μ T/cos 30°. It is taken in the plane of the
%   slip, as after a slow turn: the balance is then the least energy of teeth and friction, and
%   there is exactly one. In a joint that turns under load a tooth slides fastest a quarter
%   turn from where it is displaced most, and the moment acts across that plane (turning true;
%   both senses of rotation are taken and the larger misalignment counts). With one joint the
%   tilt keeps its size and only turns. With two joints that slide, the balance need not settle;
%   on the designs tried where it did, the misalignment was up to 16 % larger or smaller than in
%   the plane.
%   The teeth of the gears hold against the tilt with the moment of
%   gbd.calc.housingfea.crownedMoment, along the line of action of each mesh. The two lines of
%   action of a planet cross at twice the pressure angle. A planet that is free to tilt can
%   therefore line up with the sun and with the ring at once, whatever the tilt of the carrier.
%   The planets are taken all round (24 places), as a turning carrier brings them past.
%   Fields of r:
%     tilt    of the float, in the sense of rotation that misaligns a mesh most
%     f       per mesh of G, the largest misalignment along the line of action over the face
%             width [µm]: of the planet that has it worst; with dir finite with its sign
%     M       the friction moment of a joint, or the moment of the stiffer loaded diaphragm [N m]
%     stuck   the splines do not slide
%     joint   the largest angle [rad] a joint has to take when the float stands straight
%     turn    the largest angle [rad] a joint takes with the float as it stands
%     hold    the largest moment with which its mount holds a planet [N m]; NaN without P
%     ok      the balance was found
%   Upper bound: friction works at every tooth at once, no vibration helps it to slide.

if ~isfield(J, 'k') || isempty(J.k)
    J.k = NaN;
end
if nargin < 3
    P = [];
end
if isfield(J, 'turning') && J.turning
    J.turning = 1;
    r = balanced(J, G, P);
    if ~isfinite(J.k) && J.mu > 0
        J.turning = -1;
        q = balanced(J, G, P);
        worse = abs(q.f) > abs(r.f);
        if max(abs(q.f)) > max(abs(r.f))
            r.tilt = q.tilt;
        end
        r.f(worse) = q.f(worse);
        [r.turn, r.hold] = deal(max(r.turn, q.turn), max(r.hold, q.hold));
        r.ok = r.ok && q.ok;
    end
    return
end
J.turning = 0;
r = balanced(J, G, P);
end

function r = balanced(J, G, P)
% The balance for one sense of rotation, J.turning 1 or -1, or without rotation, 0.
M = 2 / pi * J.mu * J.T * 1000 / cosd(30);           % N mm
s = reshape(J.shaft, 2, 1);
if isfinite(J.arm)                                   % the coupling tilts by q = (side - reach p)/arm
    side = reshape(J.side, 2, 1) / J.arm;
    lever = J.reach / J.arm;
    gain = [1 + lever, -lever];
    away = [side, s - side];                         % what the joints have to take: gain p - away
else
    gain = 1;
    away = s;
end
free = max(vecnorm(away));
if ~isfield(G, 'crown')
    [G.crown] = deal(0);
end

% ---- the meshes: directions, how often each stands round the float, and the moment of its teeth
planets = all(isnan([G.dir]));
rigid = isempty(P);
if ~rigid && ~planets
    error('gbd:housingfea:planets', 'The planet mount needs the meshes of planets only.');
end
if planets
    at = (0:23) * 15;
    alpha = 20;
    if ~rigid
        alpha = P.alpha;
    end
else
    at = 0;
end
N = numel(at);
slope = reshape([G.slope], 2, []);
floats = isnan(slope(1, :));
scale = max([norm(s), free, vecnorm(slope(:, ~floats)), 1e-9]);
U = zeros(2, N, numel(G));
tooth = cell(1, numel(G));
for k = 1:numel(G)
    a = G(k).dir;
    if planets                                       % tangential force, the radial one out from the sun, in from the ring
        a = at + 90 - alpha * (1 - 2 * (k == numel(G)));
    end
    U(:, :, k) = [cosd(a); sind(a)];
    tooth{k} = table(G(k), 4 * scale * 1000 * G(k).width);
end
share = [G.n] / N;

% ---- the balance: Newton's method, the friction at first softened over the whole tilt
unknown = 2;
K = [];
if ~rigid
    unknown = 2 + 2 * N;
    K = zeros(2, 2, N);
    for i = 1:N
        t = [-sind(at(i)); cosd(at(i))];
        e = [cosd(at(i)); sind(at(i))];
        K(:, :, i) = 1000 * (P.k(1) * (t * t.') + P.k(2) * (e * e.'));
    end
end
sun = [];
if any(floats)
    sun = unknown + (1:2);
    unknown = unknown + 2;
end
fixed = struct('gain', gain, 'away', away, 'k', J.k, 'M', M, 'turn', eye(2), 'U', U, ...
    'UU', U([1 2 1 2], :, :) .* U([1 1 2 2], :, :), 'tooth', {tooth}, 'slope', slope, 'floats', floats, 'sun', sun, ...
    'share', share, 'w', share, 'rigid', rigid);
if J.turning ~= 0
    fixed.turn = J.turning * [0 1; -1 0];
end
if ~rigid                                            % every planet has its own equations: where they stand in the derivative
    block = @(row, col) [row; row + 1; row; row + 1] + unknown * ([col; col; col + 1; col + 1] - 1);
    first = 2 * (1:N) + 1;
    [fixed.w, fixed.K, fixed.PM] = deal(ones(size(share)), reshape(K, 4, N), 1000 * P.M);
    [fixed.own, fixed.down, fixed.right] = deal(block(first, first), block(first, ones(1, N)), block(ones(1, N), first));
    if ~isempty(sun)
        [fixed.sunRow, fixed.sunCol] = deal(block(repmat(sun(1), 1, N), first), block(first, repmat(sun(1), 1, N)));
    end
end
x = zeros(unknown, 1);
x(1:2) = 0.1 * s;
force = max([G.w] .* [G.width].^2 .* [G.n]);
found = false;
for soft = scale * [1 0.1 0.01 1e-3 1e-4]
    [R, D] = balance(x, soft, fixed);
    found = false;
    for step = 1:60
        dx = -(D + 1e-12 * trace(D) * eye(unknown)) \ R;   % a free sun and spherical planets leave no hold at all in one way
        t = 1;
        for back = 1:25
            [Rn, Dn] = balance(x + t * dx, soft, fixed);
            if norm(Rn) < (1 - 1e-4 * t) * norm(R)
                break
            end
            t = t / 2;
        end
        x = x + t * dx;
        [R, D] = deal(Rn, Dn);
        if norm(R) < 1e-7 * force || norm(t * dx) < 1e-9 * scale
            found = norm(R) < 1e-3 * force;
            break
        end
    end
end

p = x(1:2);
slip = gain .* p - away;
r = struct('tilt', p.', 'f', zeros(1, numel(G)), 'M', M / 1000, 'stuck', false, 'joint', free, ...
    'turn', max(vecnorm(slip)), 'hold', NaN, 'ok', found);
if isfinite(J.k)
    r.M = J.k * max(vecnorm(slip));
else
    r.stuck = max(vecnorm(slip)) < 1e-2 * scale;
end
q = repmat(p, 1, N);
if ~rigid
    q = reshape(x(3:2 + 2 * N), 2, N);
    r.hold = max(arrayfun(@(i) norm(K(:, :, i) * (q(:, i) - p)), 1:N)) / 1000 + P.M;
end
slope(:, floats) = x(sun);
for k = 1:numel(G)
    f = 1000 * G(k).width * sum(U(:, :, k) .* (q - slope(:, k)), 1);
    r.f(k) = max(abs(f));
    if ~planets
        r.f(k) = f;
    end
end
end

function [R, D] = balance(x, soft, e)
% The moments on the float, then on each planet [N mm], and their derivative. e are the numbers of balanced that stay.
p = x(1:2);
[Rp, Dp] = deal(zeros(2, 1), zeros(2));               % the float
for j = 1:numel(e.gain)
    v = e.gain(j) * p - e.away(:, j);
    if isfinite(e.k)
        [m, dm] = deal(1000 * e.k * v, 1000 * e.k * eye(2));
    else
        n = sqrt(v.' * v + soft^2);
        m = e.M * e.turn * v / n;
        dm = e.M * e.turn * (eye(2) - v * v.' / n^2) / n;
    end
    Rp = Rp + e.gain(j) * m;
    Dp = Dp + e.gain(j)^2 * dm;
end

% the teeth: a column for each place round the float, a derivative as [xx; yx; xy; yy]
N = size(e.U, 2);
q = p;
if ~e.rigid
    q = reshape(x(3:2 + 2 * N), 2, N);
end
[Rq, Dq] = deal(zeros(2, N), zeros(4, N));
[Rs, Ds] = deal(zeros(2, 1), zeros(4, N));            % the sun without bearings: there is one at most
for k = 1:numel(e.tooth)
    mate = e.slope(:, k);
    if e.floats(k)
        mate = x(e.sun);
    end
    [m, dm] = e.tooth{k}(sum(e.U(:, :, k) .* (q - mate), 1));
    m = m .* e.U(:, :, k);
    dm = dm .* e.UU(:, :, k);
    [Rq, Dq] = deal(Rq + e.w(k) * m, Dq + e.w(k) * dm);
    if e.floats(k)
        [Rs, Ds] = deal(-e.share(k) * sum(m, 2), dm);
    end
end
if e.rigid                                            % the planets tilt with the float
    [R, D] = deal(Rp + sum(Rq, 2), Dp + reshape(sum(Dq, 2), 2, 2));
    if ~isempty(e.sun)
        Ds = e.share(e.floats) * reshape(sum(Ds, 2), 2, 2);
        [R, D] = deal([R; Rs], [D, -Ds; -Ds, Ds]);
    end
    return
end

% the mounts of the planets
v = q - p;
n = sqrt(sum(v.^2, 1) + soft^2);
m = [e.K(1, :) .* v(1, :) + e.K(3, :) .* v(2, :); e.K(2, :) .* v(1, :) + e.K(4, :) .* v(2, :)] + e.PM * v ./ n;
dm = e.K + e.PM * ([1; 0; 0; 1] - v([1 2 1 2], :) .* v([1 1 2 2], :) ./ n.^2) ./ n;
R = [Rp - e.share(1) * sum(m, 2); reshape(Rq + m, [], 1); zeros(numel(e.sun), 1)];
D = zeros(numel(x), numel(x));
D(1:2, 1:2) = Dp + e.share(1) * reshape(sum(dm, 2), 2, 2);
D(e.own) = Dq + dm;
D(e.down) = -dm;
D(e.right) = -e.share(1) * dm;
if ~isempty(e.sun)
    R(e.sun) = Rs;
    D(e.sun, e.sun) = e.share(e.floats) * reshape(sum(Ds, 2), 2, 2);
    D(e.sunRow) = -e.share(e.floats) * Ds;
    D(e.sunCol) = -Ds;
end
end

function g = table(e, top)
% The moment of the teeth of one mesh [N mm] and its derivative over the tilt along their line
% of action, from a table up to the misalignment top [µm], straight between its points.
n = 200;
unit = e.w / e.c;
span = asinh(max(top, 10 * unit) / unit);
f = unit * sinh(span * (0:n) / n);
worn = f;
if isfield(e, 'own') && ~isempty(e.own)
    worn = gbd.calc.housingfea.runIn(f, e.own, e.over);
end
m = e.w * e.width^2 * gbd.calc.housingfea.crownedMoment(worn, e.w, e.c, e.crown);
rise = diff(m) ./ diff(f);
perRad = 1000 * e.width;
g = @read;

    function [y, dy] = read(t)
        a = abs(t) * perRad;
        k = min(floor(asinh(a / unit) / span * n) + 1, n);
        y = sign(t) .* (m(k) + rise(k) .* (a - f(k)));
        dy = rise(k) * perRad;
    end
end
