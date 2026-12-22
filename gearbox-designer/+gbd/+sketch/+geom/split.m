function [M, msg, made] = split(M, a)
%SPLIT Divide a line, polyline, arc or circle at points; nothing of it is removed.
%   [M, msg, made] = gbd.sketch.geom.split(M, a), M a drawing (gbd.sketch.empty):
%     a.id   the entity
%     a.at   one or more points, [x y] to a row; each divides at the point of the entity
%            nearest to it
%   An open path becomes one more entity per point; the first part keeps the id, made are
%   those of the others. A closed polyline is opened at a single point; a circle needs two.
%   msg (gbd.sketch.refusal) says why nothing was done.

made = zeros(1, 0);
[k, P, closed, ~, ~, msg] = pathAt(M, a);
if ~isempty(msg)
    return
end
SAME = 1e-9;
L = gbd.sketch.geom.lengths(P);
total = sum(L);
at = pointsOf(a, 'at', 1);
s = zeros(size(at, 1), 1);
for j = 1:numel(s)
    [d, on] = gbd.sketch.geom.nearest(P, at(j, :));
    [~, i] = min(d);
    s(j) = sum(L(1:i - 1)) + on(i);
end
s = sort(s);
if closed
    s = mod(s, total);
    s(total - s <= SAME) = 0;
    s = sort(s);
end
s(diff([-Inf; s]) <= SAME) = [];
if closed
    if size(P, 1) == 1 && numel(s) < 2
        msg = gbd.sketch.refusal('split_circle');
        return
    end
    ends = [s; s(1) + total];
else
    s(s <= SAME | s >= total - SAME) = [];
    if isempty(s)
        msg = gbd.sketch.refusal('split_end');
        return
    end
    ends = [0; s; total];
end
e = M.entities(k);
type = e.type;
for j = 1:numel(ends) - 1
    Q = gbd.sketch.geom.slice(P, ends(j), ends(j + 1));
    [e.type, e.geom] = gbd.sketch.geom.toGeom(Q, false, type);
    if j == 1
        M.entities(k) = e;
    else
        [M, id] = gbd.sketch.geom.put(M, e);
        made(end + 1) = id; %#ok<AGROW>
    end
end
end
