function [M, msg, made] = join(M, a)
%JOIN Lines, arcs and open polylines that meet end to end become polylines.
%   [M, msg, made] = gbd.sketch.geom.join(M, a), M a drawing (gbd.sketch.empty), a.ids the
%   entities and a.tol the gap [mm] up to which two ends are one (1e-6 when left out). Each
%   path takes the id, the layer and the place of its first entity; the others are gone. A
%   path that comes back to its start is closed. An entity that meets no other stays as it
%   is. msg (gbd.sketch.refusal) says when no two of them meet; made is empty.

made = zeros(1, 0);
if ~isfield(a, 'ids')
    a.ids = [];
end
[k, msg] = gbd.sketch.geom.editable(M, a.ids);
if ~isempty(msg)
    return
end
tol = numberOf(a, 'tol', 1e-6);
if ~(tol >= 0)
    msg = gbd.sketch.refusal('distance');
    return
end
open1 = false(size(k));
P = zeros(0, 9);
own = zeros(0, 1);
paths = cell(size(k));
for j = 1:numel(k)
    [Q, closed] = gbd.sketch.geom.pieces(M.entities(k(j)).type, M.entities(k(j)).geom);
    open1(j) = ~closed && ~isempty(Q);
    if open1(j)                                     % each path as one long piece, end to end
        paths{j} = Q;
        P(end + 1, :) = [Q(1, 1:2), Q(end, 3:4), 0 0 0 0 0]; %#ok<AGROW>
        own(end + 1, 1) = j; %#ok<AGROW>
    end
end
P(:, 5) = own;                                      % carried through the chain
C = gbd.sketch.geom.chain(P, tol);
gone = false(size(k));
for c = C
    if size(c.P, 1) < 2 && ~c.closed
        continue
    end
    members = c.P(:, 5).';
    Q = zeros(0, 9);
    for n = 1:numel(members)
        one = paths{members(n)};
        ends = [one(1, 1:2), one(end, 3:4)];
        if norm(ends - c.P(n, 1:4)) > norm(ends([3 4 1 2]) - c.P(n, 1:4))
            one = gbd.sketch.geom.reversed(one);
        end
        one(1, 1:2) = c.P(n, 1:2);
        one(end, 3:4) = c.P(n, 3:4);
        Q = [Q; one]; %#ok<AGROW>
    end
    first = min(members);
    e = M.entities(k(first));
    [e.type, e.geom] = gbd.sketch.geom.toGeom(Q, c.closed, 'polyline');
    [e, msg] = gbd.sketch.geom.checked(e);
    if ~isempty(msg)
        return
    end
    M.entities(k(first)) = e;
    gone(members(members ~= first)) = true;
end
if ~any(gone)
    msg = gbd.sketch.refusal('join_none');
    return
end
M.entities(k(gone)) = [];
end
