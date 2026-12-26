function [k, P, closed, s, i, msg] = pathAt(M, a)
% The path that an operation works on and the place on it that was clicked: the entity k =
% a.id of M, its pieces P, the place s [mm] on the path nearest to a.at and its piece i.
P = zeros(0, 9);
closed = false;
s = NaN;
i = 0;
[k, msg] = gbd.sketch.geom.editable(M, a.id);
if ~isempty(msg)
    return
end
if numel(k) ~= 1
    msg = gbd.sketch.refusal('one');
    return
end
if strcmp(M.entities(k).type, 'block')
    msg = gbd.sketch.refusal('block_first');
    return
end
[P, closed] = gbd.sketch.geom.pieces(M.entities(k).type, M.entities(k).geom);
if isempty(P)
    msg = gbd.sketch.refusal('curve_only');
    return
end
at = pointsOf(a, 'at', 1);
if isempty(at)
    msg = gbd.sketch.refusal('number');
    return
end
[d, on] = gbd.sketch.geom.nearest(P, at(1, :));
[~, i] = min(d);
L = gbd.sketch.geom.lengths(P);
s = sum(L(1:i - 1)) + on(i);
end
