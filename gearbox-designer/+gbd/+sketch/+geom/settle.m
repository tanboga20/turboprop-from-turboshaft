function [M, msg] = settle(M0, M, op, a, made)
%SETTLE The dimensions and constraints of a drawing after an operation.
%   [M, msg] = gbd.sketch.geom.settle(M0, M, op, a, made): M0 the drawing before the
%   operation op with the arguments a (gbd.sketch.apply), M after it, made the ids of its
%   new entities. Dimensions and constraints refer to places of entities; they go on with
%   the place at the same point, or are dropped when there is none (gbd.sketch.geom.follow,
%   gbd.sketch.geom.rebound). Copies get copies of the constraints among them. Then
%     - an operation that cuts entities (trim, extend, fillet, ...) keeps the constraints
%       that still hold; the arc or edge put into a corner whose ends were tied together is
%       tied to both of them instead;
%     - after a turn, a mirroring or a scaling, constraints within the set that no longer
%       hold (horizontal, a length) are dropped;
%     - all others are fulfilled again: the entities linked to those that were changed
%       follow them, or if that is not possible, the changed ones give way too.
%   msg (gbd.sketch.refusal) says when no position fulfils them, or when a fixed entity was
%   changed; M is no use then.

msg = gbd.sketch.refusal();
if any(strcmp(op, {'constrain', 'unconstrain', 'drive'}))       % these solve by themselves
    M = gbd.sketch.geom.follow(M0, M, zeros(1, 0), false);
    return
end
cut = any(strcmp(op, {'trim', 'extend', 'split', 'fillet', 'chamfer', 'join', 'explode', 'block'}));
ids = [];
for f = {'id', 'ids'}
    if isfield(a, f{1}) && isnumeric(a.(f{1}))
        ids = reshape(double(a.(f{1})), 1, []);
    end
end
new = made;
if strcmp(op, 'join')                               % the paths lie in the first of each chain
    new = ids;
end
C = M.constraints;
for k = 1:numel(C)
    places = strcmp(C(k).type, 'coincident') || (strcmp(C(k).type, 'on')) || strcmp(C(k).type, 'fixed') ...
        || (any(strcmp(C(k).type, {'horizontal', 'vertical'})) && size(C(k).refs, 1) == 2);
    for j = 1:size(C(k).refs, 1)
        piece = ~places || (strcmp(C(k).type, 'on') && j == 2);
        if strcmp(C(k).type, 'fixed')
            now = [M.entities.id] == C(k).refs(j, 1);
            if ~any(now)
                C(k).refs(j, :) = 0;
            elseif ~isequal(M.entities(now).geom, M0.entities([M0.entities.id] == C(k).refs(j, 1)).geom)
                msg = gbd.sketch.refusal('constraint_fixed');
                return
            end
        else
            C(k).refs(j, :) = gbd.sketch.geom.rebound(M0, M, new, cut, C(k).refs(j, :), piece);
        end
    end
end
there = arrayfun(@(c) all(c.refs(:, 1) ~= 0), C);
M.constraints = C(there);
M = gbd.sketch.geom.follow(M0, M, new, cut);
if isempty(M.constraints) && ~any(arrayfun(@(e) strcmp(e.type, 'dim') && e.props.driving, M.entities))
    return
end

moves = {'copy', 'rotate', 'mirror', 'scale'};
if any(strcmp(op, moves)) && ~isempty(made)
    [~, order] = ismember([M0.entities.id], ids);
    old = [M0.entities(order > 0).id];              % the copies are in this order
    for each = reshape(made, numel(old), [])
        for c = M0.constraints
            [in, at] = ismember(c.refs(:, 1), old);
            if all(in)
                c.refs(:, 1) = each(at);
                c.id = M.next;
                M.next = M.next + 1;
                M.constraints(end + 1) = c;
            end
        end
    end
end

[d, L] = gbd.sketch.geom.misses(M);
off = d > 1e-9;
if any(strcmp(op, {'fillet', 'chamfer'}))
    M = rounded(M0, M, ids, made, op);
end
if ~any(off)
    return
end
if cut
    M = dropped(M, L(off));
    return
end
changed = [ids, made];
if any(strcmp(op, moves))
    within = arrayfun(@(c) all(ismember(c.refs(:, 1), changed)), L);
    M = dropped(M, L(off & within));
    if ~any(off & ~within)
        return
    end
end
seeds = unique([changed, reshape(arrayfun(@(c) c.refs(1), L(off)), 1, [])]);
[N, ok] = gbd.sketch.geom.solve(M, seeds, [changed.', zeros(numel(changed), 1)]);
if ok
    M = gbd.sketch.geom.follow(M, N, zeros(1, 0), false);
else
    msg = gbd.sketch.refusal('constraint_holds');
end
end

function M = dropped(M, L)
% The drawing without these links: constraints go, dimensions no longer drive.
from = [L.from];
M.constraints(ismember([M.constraints.id], from)) = [];
for k = find(ismember([M.entities.id], from))
    M.entities(k).props.driving = false;
    M.entities(k).props.target = NaN;
end
end

function M = rounded(M0, M, ids, made, op)
% Ties the new piece of a corner to the two entities, when their ends were tied before.
if numel(unique(ids)) ~= 2 || numel(made) ~= 1
    return
end
tied = arrayfun(@(c) strcmp(c.type, 'coincident') && isequal(sort(c.refs(:, 1)).', sort(ids)), M0.constraints);
if ~any(tied)
    return
end
bridge = M.entities([M.entities.id] == made);
for n = 1:2
    q = gbd.sketch.geom.featureAt(bridge, n);
    for id = ids
        e = M.entities([M.entities.id] == id);
        for m = [1 size(e.geom.p, 1), 2]
            p = gbd.sketch.geom.featureAt(e, m);
            if ~isempty(p) && norm(p - q) <= 1e-7
                M.constraints(end + 1) = struct('id', M.next, 'type', 'coincident', 'refs', [id m; made n]);
                M.next = M.next + 1;
                if strcmp(op, 'fillet')
                    piece = 1;
                    if strcmp(e.type, 'polyline') && m > 1
                        piece = m - 1;
                    end
                    M.constraints(end + 1) = struct('id', M.next, 'type', 'tangent', 'refs', [id piece; made 1]);
                    M.next = M.next + 1;
                end
                break
            end
        end
    end
end
end
