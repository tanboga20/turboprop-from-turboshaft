function E = shaftEnds(P, id)
%SHAFTENDS From which ends of a shaft the parts on it can be put on.
%   E = gbd.cad.shaftEnds(P, id): P a part plan, id a part of it on which others sit
%   (P.layout.seats). E is a struct array, one element per part that stands round the shaft at
%   its place, in the order of their height along the axis, the one at the rear first:
%     part       its id
%     instance   which of its instances, a row of numbers where several stand at this height
%     z          [z0 z1] from where to where it reaches in the assembly [mm]
%     front      true when it can come from the front end (from greater z)
%     rear       true when it can come from the rear end
%   A part cannot pass what is thicker than its bore on the shaft itself, as teeth, a flange or
%   a shoulder. Splines pass through those of the hub: what the shaft has at the seat goes
%   through the part. Parts inside the shaft or beside it, as a plug or the pins of a carrier,
%   are left out, as are parts without a turned body.

E = struct('part', {}, 'instance', {}, 'z', {}, 'front', {}, 'rear', {});
parts = listOf(P.parts);
ids = cellfun(@(p) char(p.id), parts, 'UniformOutput', false);
shaft = parts{strcmp(ids, id)};
base = listOf(shaft.instances);
axis_ = base{1}.t(1:2);
[lo, hi] = ends(shaft, base{1});
for s = listOf(P.layout.seats)
    k = find(strcmp(ids, char(s{1}.part)), 1);
    if ~strcmp(char(s{1}.on), id) || isempty(k)
        continue
    end
    places = listOf(parts{k}.instances);
    at = cellfun(@(q) q.t(3), places);
    [~, ~, level] = uniquetol(at(:), 1e-6, 'DataScale', 1);
    for j = 1:max(level)
        here = find(level.' == j);
        own = here(cellfun(@(q) norm(reshape(q.t(1:2), 1, 2) - reshape(axis_, 1, 2)) < 1e-3, places(here)));
        if isempty(own)
            continue
        end
        q = places{own(1)};
        [z0, z1] = ends(parts{k}, q);
        h = z0 + 0.5:0.25:z1 - 0.5;
        bore = radii(parts{k}, q, h);
        [inner, outer] = radii(shaft, base{1}, h);
        both = ~isnan(bore) & ~isnan(outer);
        if ~any(both) || any(bore(both) <= inner(both))
            continue
        end
        least = min(bore);
        through = max([least, outer(both & bore < least + 0.05)]) + 0.05;
        [~, before] = radii(shaft, base{1}, z1 + 0.25:0.25:hi);
        [~, behind] = radii(shaft, base{1}, lo:0.25:z0 - 0.25);
        E(end + 1) = struct('part', ids{k}, 'instance', here, 'z', [z0, z1], ...
            'front', ~any(before > through), 'rear', ~any(behind > through)); %#ok<AGROW>
    end
end
if ~isempty(E)
    [~, order] = sort(cellfun(@mean, {E.z}));
    E = E(order);
end
end

function [z0, z1] = ends(p, q)
% From where to where a part reaches along the axis at the place q.
box = gbd.cad.partBox(p);
R = reshape(q.R, 3, 3);
z = q.t(3) + R(3, 3) * box([3 6]);
[z0, z1] = deal(min(z), max(z));
end

function [inner, outer] = radii(p, q, h)
% The least and the greatest radius of the turned body of a part at the place q, at these heights
% of the assembly; NaN where it has none.
R = reshape(q.R, 3, 3);
h = (h - q.t(3)) * sign(R(3, 3));
[inner, outer] = deal(nan(size(h)));
for f = listOf(p.features)
    if ~strcmp(f{1}.type, 'Shaft')
        continue
    end
    for e = listOf(f{1}.args.profile)
        a = e{1}.p;
        in = h > min(a(:, 2)) & h < max(a(:, 2));
        r = a(1, 1) + (h(in) - a(1, 2)) / (a(2, 2) - a(1, 2)) * (a(2, 1) - a(1, 1));
        inner(in) = min(inner(in), r);
        outer(in) = max(outer(in), r);
    end
end
end
