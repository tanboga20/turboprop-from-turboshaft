function [P, own, nr] = scene(M, k)
%SCENE The pieces of the entities of a drawing that can be cut, met and snapped to.
%   [P, own, nr] = gbd.sketch.geom.scene(M) has the pieces (gbd.sketch.geom.pieces) of
%   every line, polyline, circle and arc on a visible layer and of the contents of the
%   blocks placed there; own is the entity each belongs to (its row in M.entities) and nr
%   its number in that entity, 0 inside a block.
%   [P, own, nr] = gbd.sketch.geom.scene(M, k) takes the entities k of M.entities only.

E = M.entities;
if nargin < 2
    k = gbd.sketch.geom.shown(M);
end
k = reshape(k, 1, []);
type = {E(k).type};
found = cell(0, 3);

at = k(strcmp(type, 'line')).';                     % the many: all at once
if ~isempty(at)
    G = [E(at).geom];
    p = cat(3, G.p);
    found(end + 1, :) = {[reshape(permute(p, [2 1 3]), 4, []).', zeros(numel(at), 5)], at, ones(numel(at), 1)};
end
round1 = strcmp(type, 'circle') | strcmp(type, 'arc');
for j = k(round1 | strcmp(type, 'polyline'))
    Q = gbd.sketch.geom.pieces(E(j).type, E(j).geom);
    n = size(Q, 1);
    found(end + 1, :) = {Q, repmat(j, n, 1), (1:n).'}; %#ok<AGROW>
end
for j = k(strcmp(type, 'block'))
    inside = gbd.sketch.geom.contents(M, E(j));
    if ~isempty(inside)
        N = M;
        N.entities = inside;
        Q = gbd.sketch.geom.scene(N, 1:numel(inside));
        found(end + 1, :) = {Q, repmat(j, size(Q, 1), 1), zeros(size(Q, 1), 1)}; %#ok<AGROW>
    end
end
if isempty(found)
    found = {zeros(0, 9), zeros(0, 1), zeros(0, 1)};
end
P = vertcat(found{:, 1});
own = vertcat(found{:, 2});
nr = vertcat(found{:, 3});
end
