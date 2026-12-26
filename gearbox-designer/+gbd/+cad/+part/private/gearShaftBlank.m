function [seg, run, beside] = gearShaftBlank(profile, z0, z1, ra, rf)
%GEARSHAFTBLANK The profile of a shaft joined with the tip cylinder of the gear cut on it.
%   [seg, run, beside] = gearShaftBlank(profile, z0, z1, ra, rf): profile the closed path
%   (r, z) of the shaft (gbd.cad.profileArea), either way round, whose outside does not
%   turn back in z; z0 to z1 the teeth, ra and rf the radii of their tip and root circles
%   [mm]. seg is the path of the union, anticlockwise with r to the right and z up. run
%   [mm] is the length past z0 and z1 over which the shaft stays inside the root circle, up
%   to the edge of the path that leaves it, Inf where it never does; beside [mm] its
%   radii right beside the teeth.
%   Error gbd:cad:gearShaft for teeth over an end of the shaft, a shaft as thick as the tip
%   circle or hollow to the root circle, or a path that turns back.

seg = reshape(struct('type', {profile.type}, 'p', {profile.p}, 'c', {profile.c}, 'ccw', {profile.ccw}), 1, []);
rz = startOf(seg);
tol = 1e-9 * max(1, max(abs(rz(:))));
next = circshift(rz, -1);
if sum(rz(:, 1) .* next(:, 2) - next(:, 1) .* rz(:, 2)) < 0
    seg = flip(seg);
    for k = 1:numel(seg)
        seg(k).p = flipud(seg(k).p);
        seg(k).ccw = strcmp(seg(k).type, 'arc') && ~seg(k).ccw;
    end
    rz = startOf(seg);
end
% the outside: from the inmost corner of the lower end face to that of the upper one
low = inmost(rz, rz(:, 2) <= min(rz(:, 2)) + tol);
high = inmost(rz, rz(:, 2) >= max(rz(:, 2)) - tol);
seg = circshift(seg, 1 - low);
n = mod(high - low, numel(seg));
outside = seg(1:n);
inside = seg(n + 1:end);
if z0 < min(rz(:, 2)) - tol || z1 > max(rz(:, 2)) + tol
    error('gbd:cad:gearShaft', 'The teeth (z = %.4g to %.4g mm) reach over an end of the shaft (%.4g to %.4g mm).', ...
        z0, z1, min(rz(:, 2)), max(rz(:, 2)));
end
if any(arrayfun(@(e) e.p(2, 2) < e.p(1, 2) - tol, outside))
    error('gbd:cad:gearShaft', 'The outside of the shaft turns back along its axis.');
end
if radiusIn(outside, z0, z1, tol) >= ra - tol || radiusIn(inside, z0, z1, tol) >= rf - tol
    error('gbd:cad:gearShaft', ...
        'The shaft does not fit in the teeth (radii of the tip and root circles %.4g and %.4g mm).', ra, rf);
end

% below the teeth, up to a; above them, from b
below = outside([]);
for k = 1:n
    e = outside(k);
    if e.p(2, 2) < z0 - tol
        below(end + 1) = e; %#ok<AGROW>
        continue
    end
    a = e.p(1, :);
    if a(2) < z0 - tol
        a = [radiusAt(e, z0), z0];
        e.p(2, :) = a;
        below(end + 1) = e; %#ok<AGROW>
    end
    break
end
above = outside([]);
for k = n:-1:1
    e = outside(k);
    if e.p(1, 2) > z1 + tol
        above = [e, above]; %#ok<AGROW>
        continue
    end
    b = e.p(2, :);
    if b(2) > z1 + tol
        b = [radiusAt(e, z1), z1];
        e.p(1, :) = b;
        above = [e, above]; %#ok<AGROW>
    end
    break
end
% beside a shoulder of the shaft as thick as the tip circle the teeth have no edge of their own
own = [true; abs([a(1); b(1)] - ra) > tol; true];
rows = [a; ra, a(2); ra, b(2); b];
teeth = gearPath(rows(own, :));
seg = [below, teeth(1:end - 1), above, inside];            % without the edge that closes the path

beside = [a(1), b(1)];
run = [Inf Inf];
wide = @(e) max(e.p(:, 1)) > rf + tol;
k = find(arrayfun(wide, below), 1, 'last');
if ~isempty(k)
    run(1) = max(z0 - below(k).p(2, 2), 0);
end
k = find(arrayfun(wide, above), 1);
if ~isempty(k)
    run(2) = max(above(k).p(1, 2) - z1, 0);
end
end

function rz = startOf(seg)
% The start points of the edges, one row each.
p = cat(3, seg.p);
rz = reshape(p(1, :, :), 2, []).';
end

function k = inmost(rz, on)
% The row of rz with the smallest r among those marked on.
r = rz(:, 1);
r(~on) = Inf;
[~, k] = min(r);
end

function r = radiusIn(edges, z0, z1, tol)
% The largest radius of the edges at the ends of those that enter z0 < z < z1.
r = -Inf;
for e = edges
    if max(e.p(:, 2)) > z0 + tol && min(e.p(:, 2)) < z1 - tol
        r = max([r; e.p(:, 1)]);
    end
end
end

function r = radiusAt(e, z)
% The radius of an edge at z, between its ends.
p = e.p;
if strcmp(e.type, 'line')
    r = p(1, 1) + (z - p(1, 2)) / (p(2, 2) - p(1, 2)) * (p(2, 1) - p(1, 1));
else
    c = e.c;
    side = sign(mean(p(:, 1)) - c(1));
    r = c(1) + side * sqrt(max(sum((p(1, :) - c).^2) - (z - c(2))^2, 0));
end
end
