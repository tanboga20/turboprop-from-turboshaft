function p = drill(p, ribs, holes)
%DRILL Oilways in a planned part: ribs of metal, straight holes, and the volume they change.
%   p = gbd.cad.oil.drill(p, ribs, holes)
%
%   p: a part of gbd.cad.newPart whose body is made of turned profiles, pads and pockets.
%   ribs, holes: struct arrays, [] for none, with name (of the feature), from and to [x y z]
%   in the frame of the part and d [mm]: straight round bars with flat ends, at any slant.
%     A rib ('Rod', args from, to, d) adds metal. It comes before the first bearing seat
%     ('Boss_1', else 'Bore_1') in the order of the features, so that seats, passes and
%     bolt holes cut through it as they do through the walls. With the field trim true it
%     comes before the 'Trim_<k>' cuts at the parting faces as well.
%     A hole ('Drill', args from, to, d) comes last and goes through everything.
%   Volume and mass follow: every bar changes the volume by the metal it adds or takes in its
%   own room. That length is exact along lines parallel to the bar (private/metalOn) and is
%   summed over its circle by Gauss's rule, in pieces between the flat faces along the bar.
%   What two holes share is taken away once.
%   Error gbd:cad:oil:drill for a bar without a length or a diameter.

for q = reshape(ribs, 1, [])
    names = {p.features.name};
    stop = {'Boss_', 'Bore_'};
    if isfield(q, 'trim') && q.trim
        stop{end + 1} = 'Trim_'; %#ok<AGROW>
    end
    k = find(startsWith(names, stop), 1);
    if isempty(k)
        k = numel(names) + 1;
    end
    p = with(p, q, 'Rod', k);
end
for q = reshape(holes, 1, [])
    p = with(p, q, 'Drill', numel(p.features) + 1);
end
if ~isempty(p.material)
    p.mass_kg = p.volume_mm3 * gbd.cad.material(p.material).rho * p.fill;
end
end

function p = with(p, q, type, k)
% The part with one more bar as its k-th feature.
L = norm(q.to - q.from);
if ~(L > 0 && q.d > 0)
    error('gbd:cad:oil:drill', 'The oilway %s of %s has no length or no diameter.', q.name, p.id);
end
f = struct('name', q.name, 'type', type, 'body', 'PartBody', 'count', 1, ...
    'args', struct('from', q.from, 'to', q.to, 'd', q.d));
new = [p.features(1:k - 1), f, p.features(k:end)];
[A, w, u] = rays(q, new);
[~, ~, before] = metalOn(p.features, A, u, L);
[~, ~, after] = metalOn(new, A, u, L);
p.volume_mm3 = p.volume_mm3 + w.' * (after - before);
p.features = new;
end

function [A, w, u] = rays(q, features)
% Lines that fill a bar: their starts, the area each stands for and their direction. Beside a
% flat face along the bar the lines jump from metal to air, so the circle is cut there, and
% Gauss's rule is taken in each piece: at the heights of the faces where the bar lies across the
% Z axis, and where the sides of the housing's ribs pass the ends of the bar, at any slant. A bar
% along Z in a housing with ribs is taken ring by ring (rings).
u = (q.to - q.from) / norm(q.to - q.from);
r = q.d / 2;
ribs = ribsNear(q, features);
if norm(u(1:2)) < 1e-9 && ~isempty(ribs) && norm(q.from(1:2)) > r
    [A, w] = rings(q, ribs, features);
    return
end
at = sidesOfRibs(q, u, ribs);
if abs(u(3)) < 1e-9 || ~isempty(at)
    if abs(u(3)) < 1e-9
        z = heights(features) - q.from(3);
        cuts = asin(uniquetol(z(abs(z) < r * (1 - 1e-9)), 1e-9, 'DataScale', 1) / r);
    else
        cuts = [-1; 0; 1] * pi / 4;
    end
    if ~isempty(at)                                        % and where the circle is as wide as such a side is far
        cuts = uniquetol([cuts; acos(abs(at.') / r); -acos(abs(at.') / r)], 1e-9, 'DataScale', 1);
    end
    cuts = [-pi / 2; cuts; pi / 2];
    [x, g] = gauss(6);
    [y, h] = gauss(12);
    n = numel(cuts) - 1;
    f = (cuts(1:n) + cuts(2:n + 1)).' / 2 + x * diff(cuts).' / 2;      % the height is r sin(f)
    g = g * diff(cuts).' / 2;
    c = r * cos(f(:));                                     % half the width of the strip there
    ends = [-c, min(max(repmat(at, numel(c), 1), -c), c), c];
    [A, w] = deal(zeros(0, 3), zeros(0, 1));
    across = [-u(2), u(1), 0] / norm(u(1:2));
    for k = 1:size(ends, 2) - 1
        half = (ends(:, k + 1) - ends(:, k)) / 2;
        side = (ends(:, k) + ends(:, k + 1)) / 2 + half * y.';
        up = repmat(r * sin(f(:)), 1, numel(y));
        A = [A; q.from + side(:) * across + up(:) * cross(u, across)]; %#ok<AGROW>
        w = [w; reshape((g(:) .* (c .* half)) * h.', [], 1)]; %#ok<AGROW>
    end
    [A, w] = deal(A(w > 0, :), w(w > 0));
    return
end
[x, g] = gauss(12);
n = 48;
E = null(u).';
s = r * sqrt((1 + x) / 2);                 % the rule is taken over r²
t = 2 * pi * ((1:n) - 0.5) / n;
[s, t] = ndgrid(s, t);
A = q.from + s(:) .* cos(t(:)) * E(1, :) + s(:) .* sin(t(:)) * E(2, :);
w = repmat(g / 2 * pi * r^2 / n, n, 1);
end

function [A, w] = rings(q, ribs, features)
% The lines of a bar along Z, ring by ring about the Z axis: cut at the radii of the turned faces and
% of the places where the side of a rib leaves the bar, and along each ring at both sides of the ribs.
r = q.d / 2;
far = norm(q.from(1:2));
R = [radii(features); reshape(vertcat(ribs.r), [], 1)];
for a = ribs
    s = [-1 1] * a.t / 2 - q.from(1:2) * [-sind(a.angle); cosd(a.angle)];
    s = sqrt(r^2 - s(abs(s) < r).^2);
    R = [R; hypot(a.t / 2, q.from(1:2) * [cosd(a.angle); sind(a.angle)] + [s, -s]).']; %#ok<AGROW>
end
R = R - far;
cuts = asin(uniquetol([-r; R(abs(R) < r * (1 - 1e-9)); r], 1e-9, 'DataScale', 1) / r);
[x, h] = gauss(12);
n = numel(cuts) - 1;
f = (cuts(1:n) + cuts(2:n + 1)).' / 2 + x * diff(cuts).' / 2;          % a ring's radius is far + r sin(f)
g = h * diff(cuts).' / 2;
R = far + r * sin(f(:));
c = acos(min(max((far^2 + R.^2 - r^2) ./ (2 * far * R), -1), 1));      % half the angle of the bar on it
off = zeros(numel(R), 0);
for a = ribs
    turn = mod(a.angle - atan2d(q.from(2), q.from(1)) + 180, 360) - 180;
    off = [off, turn * pi / 180 + asin(min(a.t / 2 ./ R, 1)) * [-1 1]]; %#ok<AGROW>
end
ends = [-c, sort(min(max(off, -c), c), 2), c];
[A, w] = deal(zeros(0, 3), zeros(0, 1));
for k = 1:size(ends, 2) - 1
    half = (ends(:, k + 1) - ends(:, k)) / 2;
    t = atan2(q.from(2), q.from(1)) + (ends(:, k) + ends(:, k + 1)) / 2 + half * x.';
    s = repmat(R, 1, numel(x));
    A = [A; s(:) .* cos(t(:)), s(:) .* sin(t(:)), repmat(q.from(3), numel(s), 1)]; %#ok<AGROW>
    w = [w; reshape((g(:) .* (r * cos(f(:)) .* R .* half)) * h.', [], 1)]; %#ok<AGROW>
end
[A, w] = deal(A(w > 0, :), w(w > 0));
end

function ribs = ribsNear(q, features)
% The ribs of a housing (the args of its gussets, gbd.cad.part.gussetAt) that a bar may meet.
ribs = struct('angle', {}, 't', {}, 'r', {}, 'z', {});
[lo, hi] = deal(min(q.from(3), q.to(3)) - q.d / 2, max(q.from(3), q.to(3)) + q.d / 2);
for f = reshape(features, 1, [])
    a = f.args;
    if isfield(a, 'angle') && a.z1 > lo && a.z0 < hi ...
            && max([q.from(1:2); q.to(1:2)] * [cosd(a.angle); sind(a.angle)]) > a.r(1) - q.d / 2
        ribs(end + 1) = struct('angle', a.angle, 't', a.t, 'r', a.r, 'z', a.z); %#ok<AGROW>
    end
end
end

function at = sidesOfRibs(q, u, ribs)
% How far from the middle of a bar, across it and level, the sides of the ribs pass its two ends: a
% row, rising, only those that cut its circle.
at = zeros(1, 0);
if norm(u(1:2)) < 1e-9
    return
end
across = [-u(2), u(1)] / norm(u(1:2));
for a = ribs
    s = [-sind(a.angle); cosd(a.angle)];
    if abs(across * s) > 0.1
        at = [at, reshape(([-1 1] * a.t / 2 - [q.from(1:2); q.to(1:2)] * s) / (across * s), 1, [])]; %#ok<AGROW>
    end
end
at = uniquetol(at(abs(at) < q.d / 2 * (1 - 1e-9)), 1e-9, 'DataScale', 1);
end

function R = radii(features)
% The radii of the round faces of a part about the Z axis.
R = zeros(0, 1);
for f = reshape(features, 1, [])
    if isfield(f.args, 'profile')
        p = vertcat(f.args.profile.p);
        R = [R; p(:, 1)]; %#ok<AGROW>
    end
    if isfield(f.args, 'circles') && ~isempty(f.args.circles)
        c = f.args.circles;
        R = [R; c(hypot(c(:, 1), c(:, 2)) < 1e-9, 3) / 2]; %#ok<AGROW>
    end
    if isfield(f.args, 'outline')
        for s = reshape(f.args.outline, 1, [])
            if ~strcmp(s.type, 'line') && norm(s.c) < 1e-9
                R = [R; norm(s.p(1, :))]; %#ok<AGROW>
            end
        end
    end
end
end

function z = heights(features)
% The heights of the flat faces of a part.
z = zeros(0, 1);
for f = reshape(features, 1, [])
    if isfield(f.args, 'z0')
        z = [z; f.args.z0; f.args.z1]; %#ok<AGROW>
    elseif isfield(f.args, 'profile')
        p = vertcat(f.args.profile.p);
        z = [z; p(:, 2)]; %#ok<AGROW>
    elseif isfield(f.args, 'from') && norm(f.args.to(1:2) - f.args.from(1:2)) < 1e-9
        z = [z; f.args.from(3); f.args.to(3)]; %#ok<AGROW>    % a bar along Z
    end
end
end

function [x, w] = gauss(n)
% The places and weights of Gauss's rule with n points on [-1 1], from the eigenvalues of
% its matrix (Golub and Welsch).
persistent kept
if isempty(kept)
    kept = cell(1, 20);
end
if isempty(kept{n})
    b = (1:n - 1) ./ sqrt(4 * (1:n - 1).^2 - 1);
    [V, D] = eig(diag(b, 1) + diag(b, -1));
    kept{n} = {diag(D), 2 * V(1, :).'.^2};
end
[x, w] = kept{n}{:};
end
