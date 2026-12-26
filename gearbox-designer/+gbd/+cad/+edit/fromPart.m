function E = fromPart(part)
%FROMPART The editable list of a shaft, a planet pin or a gear of the part plan.
%   E = gbd.cad.edit.fromPart(part): part of the kind 'shaft', 'pin' or 'gear' as the
%   builders of gbd.cad.part make it; it is only read. E has the fields
%     part    its id
%     kind    its kind
%     body    'shaft' (a shaft, a pin, a gear cut on its shaft) or 'disc' (the blank of a
%             disc gear)
%     z0      where the part starts along its axis [mm]
%     df, mn  root diameter and module of a gear [mm], NaN for the others
%     last    the highest number an item has had
%     items   struct array with id, type, on, side, form and the sizes of
%             gbd.cad.edit.types
%   An item keeps its id for good: the type with its number, 'step3'. The items of the
%   design are numbered in order, so the same part always gives the same ids; a new one gets
%   last + 1, and the number of a deleted one is never given again.
%
%   A shaft body is read from its profile: a cylinder between two faces is a step (the one
%   under the teeth is locked), a 45° edge a chamfer, an arc a fillet, the inside the bore.
%   The steps lie in the list in their order along z. A disc is read from its parameters.
%   Errors: gbd:cad:editKind for another kind of part, gbd:cad:editProfile for a profile that
%   is not made of these.

if ~any(strcmp(part.kind, {'shaft', 'pin', 'gear'}))
    error('gbd:cad:editKind', 'The part editor takes shafts, planet pins and gears, not %s.', part.id);
end
E = struct('part', part.id, 'kind', part.kind, 'body', 'shaft', 'z0', 0, 'df', NaN, 'mn', NaN, ...
    'last', 0, 'items', newItem());
if strcmp(part.kind, 'gear')
    [E.df, E.mn] = deal(part.gear.df, part.gear.mn);
end
if strcmp(part.kind, 'gear') && ~isnan(paramOf(part, 'bore'))
    E.body = 'disc';
    E = discItems(E, part);
else
    E = shaftItems(E, part);
end
end

function E = discItems(E, part)
E = put(E, 'gear', 'd', part.gear.da, 'L', part.gear.b);
E = put(E, 'bore', 'd', paramOf(part, 'bore'));
if ~isnan(paramOf(part, 'hub_d'))
    E = put(E, 'hub', 'd', paramOf(part, 'hub_d'), 'L', paramOf(part, 'hub_len'));
end
if ~isnan(paramOf(part, 'web'))
    E = put(E, 'rim', 't', paramOf(part, 'rim'));
    E = put(E, 'web', 't', paramOf(part, 'web'));
end
c = paramOf(part, 'chamfer');
if ~isnan(c)
    for side = {'start', 'end'}
        E = put(E, 'chamfer', 'on', E.items(strcmp({E.items.type}, 'bore')).id, 'side', side{1}, 'c', c);
    end
end
end

function E = shaftItems(E, part)
[outside, ri, tol] = outsideOf(part.profile);
p = cat(3, outside.p);
r = reshape(p(:, 1, :), 2, []);
z = reshape(p(:, 2, :), 2, []);
line = strcmp({outside.type}, 'line');
face = line & abs(diff(z)) <= tol;
at = uniquetol(z(1, face), tol, 'DataScale', 1);
E.z0 = at(1);
teeth = [NaN NaN];
if strcmp(part.kind, 'gear')
    s = part.surfaces(strcmp({part.surfaces.id}, 'teeth'));
    teeth = [s.z0, s.z1];
end
n = numel(at) - 1;
corner = cell(0, 4);                       % type, step, side, size
for k = 1:n
    in = find(~face & min(z) >= at(k) - tol & max(z) <= at(k + 1) + tol);
    flat = in(line(in) & abs(diff(r(:, in))) <= tol);
    R = max(reshape(r(:, in), 1, []));
    if ~isempty(flat)
        R = r(1, flat(1));
    end
    if all(abs(at(k:k + 1) - teeth) <= 1e-6)
        E = put(E, 'teeth', 'd', 2 * R, 'L', at(k + 1) - at(k));
    else
        E = put(E, 'step', 'd', 2 * R, 'L', at(k + 1) - at(k));
    end
    for j = setdiff(in, flat)
        [dr, dz] = deal(diff(r(:, j)), diff(z(:, j)));
        if line(j)
            if abs(abs(dr) - dz) > 1e-6
                badProfile(part);
            end
            corner(end + 1, :) = {'chamfer', k, sideOf(dr > 0), dz}; %#ok<AGROW>
        else
            corner(end + 1, :) = {'fillet', k, sideOf(dr < 0), ...
                hypot(r(1, j) - outside(j).c(1), z(1, j) - outside(j).c(2))}; %#ok<AGROW>
        end
    end
end
steps = {E.items.id};
if ri > tol
    E = put(E, 'bore', 'd', 2 * ri);
end
size_ = struct('chamfer', 'c', 'fillet', 'r');
for k = 1:size(corner, 1)
    E = put(E, corner{k, 1}, 'on', steps{corner{k, 2}}, 'side', corner{k, 3}, ...
        size_.(corner{k, 1}), corner{k, 4});
end
end

function [outside, ri, tol] = outsideOf(seg)
% The edges from the inmost corner of the end of least z, round the outside, to that of the
% other end; the radius of the bore.
seg = reshape(seg, 1, []);
rz = startOf(seg);
tol = 1e-9 * max(1, max(abs(rz(:))));
next = circshift(rz, -1);
if sum(rz(:, 1) .* next(:, 2) - next(:, 1) .* rz(:, 2)) < 0
    seg = flip(seg);
    for k = 1:numel(seg)
        seg(k).p = flipud(seg(k).p);
    end
    rz = startOf(seg);
end
low = inmost(rz, rz(:, 2) <= min(rz(:, 2)) + tol);
high = inmost(rz, rz(:, 2) >= max(rz(:, 2)) - tol);
seg = circshift(seg, 1 - low);
n = mod(high - low, numel(seg));
outside = seg(1:n);
r = cat(1, seg(n + 1:end).p);
ri = r(1, 1);
if any(abs(r(:, 1) - ri) > tol)
    badProfile();
end
end

function rz = startOf(seg)
p = cat(3, seg.p);
rz = reshape(p(1, :, :), 2, []).';
end

function k = inmost(rz, on)
r = rz(:, 1);
r(~on) = Inf;
[~, k] = min(r);
end

function s = sideOf(start)
s = 'end';
if start
    s = 'start';
end
end

function badProfile(varargin)
error('gbd:cad:editProfile', ['The part editor takes a profile of cylinders, faces, 45° chamfers and ' ...
    'fillets round one straight bore.']);
end

function E = put(E, type, varargin)
E.last = E.last + 1;
E.items(end + 1) = newItem(type, E.last, varargin{:});
end
