function [M, msg, made] = extend(M, a)
%EXTEND Lengthen a line, an arc or the end of a polyline to the entity it meets next.
%   [M, msg, made] = gbd.sketch.geom.extend(M, a), M a drawing (gbd.sketch.empty):
%     a.id      the entity
%     a.at      a point [x y]: the end of the entity nearer to it is lengthened
%     a.edges   ids of the entities it may run to, every visible one when left out
%   A straight end goes on along its line, an arc along its circle. The boundary itself is
%   not lengthened: the end has to meet it. msg (gbd.sketch.refusal) says why nothing was
%   done; made is empty.

made = zeros(1, 0);
[k, P, closed, s, ~, msg] = pathAt(M, a);
if isempty(msg) && closed
    msg = gbd.sketch.refusal('extend_closed');
end
if ~isempty(msg)
    return
end
SAME = 1e-9;
back = s < sum(gbd.sketch.geom.lengths(P)) / 2;
if back
    P = gbd.sketch.geom.reversed(P);
end
tip = P(end, :);
L = gbd.sketch.geom.lengths(tip);
B = edgesOf(M, a, k);
[x, y, sa, sb] = gbd.sketch.geom.meet(repmat(tip, size(B, 1), 1), B);
ok = sa > L + SAME & sb >= -SAME & sb <= gbd.sketch.geom.lengths(B) + SAME;
sa(~ok) = Inf;
[to, j] = min(sa(:));
if isempty(to) || isinf(to)
    msg = gbd.sketch.refusal('extend_none');
    return
end
tip = gbd.sketch.geom.part(tip, 0, to);
tip(3:4) = [x(j), y(j)];
P(end, :) = tip;
if back
    P = gbd.sketch.geom.reversed(P);
end
e = M.entities(k);
[e.type, e.geom] = gbd.sketch.geom.toGeom(P, false, e.type);
[e, msg] = gbd.sketch.geom.checked(e);
if isempty(msg)
    M.entities(k) = e;
end
end
