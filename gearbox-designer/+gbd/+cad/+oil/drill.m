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
%   summed over its circle by Gauss's rule, in strips between the flat faces of the part.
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
% flat face the lines jump from metal to air, so the circle of a bar across the Z axis is cut
% into strips at the heights of the faces, and Gauss's rule is taken in each of them.
u = (q.to - q.from) / norm(q.to - q.from);
r = q.d / 2;
if abs(u(3)) < 1e-9
    z = heights(features) - q.from(3);
    cuts = [-pi / 2; asin(uniquetol(z(abs(z) < r * (1 - 1e-9)), 1e-9, 'DataScale', 1) / r); pi / 2];
    [x, g] = gauss(6);
    [y, h] = gauss(12);
    n = numel(cuts) - 1;
    f = (cuts(1:n) + cuts(2:n + 1)).' / 2 + x * diff(cuts).' / 2;      % the height is r sin(f)
    g = g * diff(cuts).' / 2;
    c = r * cos(f(:));                                     % half the width of the strip there
    side = c * y.';
    up = repmat(r * sin(f(:)), 1, numel(y));
    w = (g(:) .* c.^2) * h.';
    A = q.from + side(:) * [-u(2), u(1), 0] + up(:) * [0 0 1];
    w = w(:);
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
