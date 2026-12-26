function p = part(B, body, turn)
%PART The propeller blade as a part of the part plan, for CATIA.
%   p = gbd.blade.part(B, body, turn): the blade B (gbd.blade.design, gbd.blade.form), its
%   body (gbd.blade.body: round shank, mass) and the turn [deg] added to B.beta, so that the
%   blade stands as it does in flight (the field .turn of gbd.blade.atPower). p is a
%   gbd.cad.newPart of the kind 'blade' and goes through gbd.cad.numbering and
%   gbd.cad.vbs.partScript like every other part; gbd.blade.cadPlan makes the plan of it.
%
%   Frame: Z is the axis about which the blade turns in its hub, z = 0 on the propeller shaft.
%   X points forward along that shaft. The propeller turns clockwise seen from behind, so
%   the nose of a section points to -Y. The centroid of every section lies on Z.
%
%   One feature, 'Blade' of the type 'CloseSurface' in the main body, args:
%     sections  struct array with .z and a path of one spline round the section and one
%               straight trailing edge: .points [x y] and .edges (as gbd.cad.toothSpace gives
%               the space of a gear), each starting at the same corner. A surface is laid
%               through all of them and closed by the planes of its ends.
%   The first two sections are the round shank, from its root to half way to the first station
%   of the blade; from there the surface runs into the first section.
%   Assumptions of the app: the trailing edge is at least EDGE = 1 mm thick, the thinnest one that can be
%   made and handled, and the blade ends square where it is no longer three times as thick.
%
%   volume_mm3 is that of the solid between the sections, each point of them carried on along
%   Z by a spline over the length round the section. mass_kg is that of gbd.blade.body: a hollow
%   or a foam-filled blade weighs less than its solid, whose inside this part does not show.
%   params: length, shank diameter, greatest chord, angle at 75 % of the radius, mass.

EDGE = 1;
N = 33;                                             % points round a section
STATIONS = 13;
mm = 1000;
[r, c] = deal(mm * B.r(:), mm * B.c(:));
[r0, d] = deal(mm * body.root, mm * body.shank);
last = find(c .* B.tc(:) >= 3 * EDGE, 1, 'last');
k = unique(round(linspace(1, last, STATIONS)));
beta = (B.beta(k) + turn) * pi / 180;
round_ = zeros(N, 2, 2);
a = asin(EDGE / d);
a = linspace(a, 2 * pi - a, N).';                   % from the trailing edge over the upper side
for i = 1:2
    round_(:, :, i) = placed(d / 2 * [cos(a), sin(a)], beta(1));
end
z = [r0, r0 + (r(1) - r0) / 2, r(k).'];
P = cat(3, round_, zeros(N, 2, numel(k)));
for i = 1:numel(k)
    [x, y, G] = gbd.blade.outline(B.family, B.tc(k(i)), B.cld(k(i)));
    P(:, :, i + 2) = placed(c(k(i)) * open([x(:) - G.xc, y(:) - G.yc], EDGE / c(k(i)), N), beta(i));
end
edges = struct('type', {'spline', 'line'}, 'i0', {1, N}, 'i1', {N, 1});
S = struct('z', num2cell(z), 'points', reshape(num2cell(P, [1 2]), 1, []), 'edges', edges);

p = gbd.cad.newPart('blade', 'blade');
p.make_buy = 'make';
p.group = 1;
p.qty = B.blades;
p.refs(end + 1) = struct('name', 'AXIS_Z', 'type', 'line', 'z', NaN, 'use', 'axis');
p.refs(end + 1) = struct('name', 'REF_A', 'type', 'plane', 'z', r0, 'use', 'axial');
p.features(end + 1) = struct('name', 'Blade', 'type', 'CloseSurface', 'body', 'PartBody', 'count', 1, ...
    'args', struct('sections', S));
p.volume_mm3 = volume(P, z);
p.mass_kg = body.mass;
at75 = interp1(r / (mm * B.D / 2), B.beta(:) + turn, 0.75);
Q = {'length', z(end) - r0, 'mm'; 'shank', d, 'mm'; 'chord', max(c(k)), 'mm'; 'beta75', at75, 'deg'; ...
    'edge', EDGE, 'mm'; 'mass', body.mass, 'kg'};
for q = Q.'
    p.params(end + 1) = struct('name', q{1}, 'value', q{2}, 'unit', q{3}, 'source', '');
end
end

function xy = open(P, t, n)
% n points round the outline P (chord 1, tail over the upper side to the nose and back), from
% the place where it is t thick at the tail to the same place on the lower side.
m = (size(P, 1) + 1) / 2;
thick = vecnorm(P(1:m, :) - flipud(P(m:end, :)), 2, 2);
i = find(thick >= t, 1);
at = 1;
if i > 1
    at = i - 1 + (t - thick(i - 1)) / (thick(i) - thick(i - 1));
end
xy = interp1(1:size(P, 1), P, linspace(at, size(P, 1) + 1 - at, n), 'pchip');
end

function xy = placed(P, beta)
% P [towards the tail, towards the upper side] in the frame of the part at the blade angle beta
xy = [-P(:, 1) * sin(beta) + P(:, 2) * cos(beta), P(:, 1) * cos(beta) + P(:, 2) * sin(beta)];
end

function V = volume(P, z)
% The solid between the sections; the points of each are spread evenly round it first, as the
% surface couples them.
s = linspace(0, 1, 241).';
Q = zeros(numel(s), 2, numel(z));
for i = 1:numel(z)
    l = [0; cumsum(vecnorm(diff(P(:, :, i)), 2, 2))];
    u = linspace(0, 1, 40 * size(P, 1)).';
    fine = interp1(l / l(end), P(:, :, i), u, 'spline');
    L = [0; cumsum(vecnorm(diff(fine), 2, 2))];
    Q(:, :, i) = interp1(L / L(end), fine, s);
end
zz = linspace(z(1), z(end), 801);
A = zeros(size(zz));
C = pchip(z, reshape(Q, [], numel(z)), zz);
C = reshape(C, numel(s), 2, []);
for i = 1:numel(zz)
    [x, y] = deal(C(:, 1, i), C(:, 2, i));
    A(i) = abs(sum(x .* y([2:end, 1]) - x([2:end, 1]) .* y)) / 2;
end
V = trapz(zz, A);
end
