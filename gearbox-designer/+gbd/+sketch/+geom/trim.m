function [M, msg, made] = trim(M, a)
%TRIM Cut a line, polyline, arc or circle where other entities cross it.
%   [M, msg, made] = gbd.sketch.geom.trim(M, a), M a drawing (gbd.sketch.empty):
%     a.id      the entity
%     a.at      the point [x y] clicked on it: it is in the part between the two crossings
%               next to it, or between one and the end of the entity
%     a.edges   ids of the entities that cut, every visible one when left out
%     a.erase   false (default): the part clicked on stays and the rest goes, alike for
%               every type; true: that part goes and the rest stays
%   A polyline that crosses itself is cut there too. A closed path needs two crossings. The
%   rest of a line cut in its middle is a second entity, made its id; the first keeps its
%   own. msg (gbd.sketch.refusal) says why nothing was done; M is as before then.

made = zeros(1, 0);
[k, P, closed, s, ~, msg] = pathAt(M, a);
if ~isempty(msg)
    return
end
SAME = 1e-9;
L = gbd.sketch.geom.lengths(P);
total = sum(L);
from = [0; cumsum(L(1:end - 1, 1))];
C = gbd.sketch.geom.crossings(P, edgesOf(M, a, k));
cuts = from(C(:, 1)) + C(:, 3);
O = gbd.sketch.geom.crossings(P, P);                % the path with itself, not at its corners
O = O(O(:, 1) < O(:, 2), :);
s1 = from(O(:, 1)) + O(:, 3);
s2 = from(O(:, 2)) + O(:, 4);
apart = abs(s1 - s2) > SAME & ~(closed & total - abs(s1 - s2) <= SAME);
cuts = sort([cuts; s1(apart); s2(apart)]);
cuts = min(max(cuts, 0), total);
cuts(diff([-Inf; cuts]) <= SAME) = [];
if closed
    if numel(cuts) > 1 && cuts(1) + total - cuts(end) <= SAME
        cuts(end) = [];
    end
    if numel(cuts) < 2
        msg = gbd.sketch.refusal('trim_closed');
        return
    end
    before = find(cuts <= s, 1, 'last');
    if isempty(before) || before == numel(cuts)     % the part over the start of the path
        part = [cuts(end), cuts(1) + total];
    else
        part = cuts(before:before + 1).';
    end
    if erases(a)
        part = [part(2), part(1) + total];
        if part(1) >= total
            part = part - total;
        end
    end
    Q = {gbd.sketch.geom.slice(P, part(1), part(2))};
else
    cuts(cuts <= SAME | cuts >= total - SAME) = [];
    if isempty(cuts)
        msg = gbd.sketch.refusal('trim_none');
        return
    end
    ends = [0; cuts; total];
    i = max(1, find(ends(1:end - 1) <= s, 1, 'last'));
    if erases(a)
        stretch = [0, ends(i); ends(i + 1), total];
        stretch(stretch(:, 2) - stretch(:, 1) <= SAME, :) = [];
    else
        stretch = [ends(i), ends(i + 1)];
    end
    Q = cell(1, size(stretch, 1));
    for j = 1:numel(Q)
        Q{j} = gbd.sketch.geom.slice(P, stretch(j, 1), stretch(j, 2));
    end
end
e = M.entities(k);
[e.type, e.geom] = gbd.sketch.geom.toGeom(Q{1}, false, e.type);
M.entities(k) = e;
if numel(Q) > 1
    [e.type, e.geom] = gbd.sketch.geom.toGeom(Q{2}, false, M.entities(k).type);
    [M, made] = gbd.sketch.geom.put(M, e);
end
end

function tf = erases(a)
tf = isfield(a, 'erase') && isscalar(a.erase) && a.erase ~= 0;
end
