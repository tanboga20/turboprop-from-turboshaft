function tf = overlaps(A, mm)
%OVERLAPS Whether a text or a sign beside a view still stands on something.
%   tf = overlaps(A, mm): A.V, A.D and A.M the views, dimensions and marks placed at one scale, in
%   mm from the origin of their view (layoutSheet), mm the sizes of the drawing rules. True where
%     - two texts, frames or signs lie on one another,
%     - one lies on the part, or one inside a hollow part on a cut face,
%     - a dimension line, a leader or the line of a cut runs through one of them,
%     - a leader lies on the line of a dimension it does not belong to.
%   The layout then looks for a paper or a scale with more room.

tf = true;
for v = A.V
    D = A.D(strcmp({A.D.view}, v.name));
    his = find(strcmp({A.M.view}, v.name));
    M = A.M(his);
    n = [numel(D), numel(M)];
    of = zeros(1, n(2));                   % the dimension of each mark, counted in D
    for k = find([M.dim] > 0)
        of(k) = find(find(strcmp({A.D.view}, v.name)) == M(k).dim, 1);
    end
    boxes = zeros(0, 4);
    [lines, owner] = deal(zeros(0, 4), zeros(0, 1));
    for k = 1:n(1)
        d = D(k);
        half = [gbd.cad.drw.textWidth(d.text, mm.text_dim) + 0.7 * mm.text_dim * d.basic, mm.text_dim * (1 + 0.6 * d.basic)] / 2;
        if d.turned
            half = fliplr(half);
        end
        boxes(end + 1, :) = [d.textAt - half, d.textAt + half]; %#ok<AGROW>
        add([d.line(1:end - 1, :), d.line(2:end, :); d.ext], k);
    end
    for k = 1:n(2)
        m = M(k);
        if isempty(m.box)
            boxes(end + 1, :) = NaN; %#ok<AGROW>
        else
            boxes(end + 1, :) = m.box; %#ok<AGROW>
        end
        add(m.ext, n(1) + k);
        if ~isempty(m.leader)
            add([m.leader(1:end - 1, :), m.leader(2:end, :)], n(1) + k);
        end
    end
    if ~isempty(v.labelBox)
        boxes(end + 1, :) = v.labelBox; %#ok<AGROW>
    end
    for c = v.cuts
        add([c.line(1:2:end, :), c.line(2:2:end, :)], 0);
    end
    if any(any(triu(boxHit(boxes, boxes), 1)))
        return
    end
    place = arrayfun(@(d) d.place{1}, D, 'UniformOutput', false);
    bore = strcmp(place, 'bore');
    within = arrayfun(@(k) of(k) > 0 && bore(max(of(k), 1)) || isequal(M(k).inner, true), 1:n(2));
    rest = false(1, size(boxes, 1) - sum(n));
    inside = logical([bore, within, rest]);                       % without marks within is an empty double
    onPart = ~inside & ~logical([strcmp(place, 'in'), false(1, n(2)), rest]);
    if any(any(boxHit(boxes(onPart, :), v.mask * v.scale))) ...
            || any(cellfun(@(q) onFace(boxes(inside, :), q * v.scale), v.hatch))
        return
    end
    through = segHit(lines, boxes) & ~isnan(boxes(:, 1)).';       % a mark without a box has nothing to cross
    if any(any(through & owner ~= 1:size(boxes, 1)))
        return
    end
    for k = find(~cellfun(@isempty, {M.leader}))
        for j = setdiff(1:n(1), of(k))
            if alongside(M(k).leader, D(j).line)
                return
            end
        end
    end
end
tf = false;

    function add(q, k)
        lines = [lines; q];
        owner = [owner; repmat(k, size(q, 1), 1)];
    end
end

function tf = onFace(b, q)
% Whether one of the boxes b stands on the cut face q, a polygon. The box round a face in the
% form of an L would take in its free corner.
corners = reshape(b(:, [1 2 3 2 3 4 1 4]).', 2, []).';
q = q([1:end, 1], :);
tf = any(any(segHit([q(1:end - 1, :), q(2:end, :)], b))) || any(inpolygon(corners(:, 1), corners(:, 2), q(:, 1), q(:, 2)));
end

function tf = alongside(p, q)
% Whether a piece of the path p lies on one of q: less than 1 mm apart over more than 1 mm.
tf = false;
for i = 1:size(p, 1) - 1
    len = norm(p(i + 1, :) - p(i, :));
    if len < 1e-9
        continue
    end
    e = (p(i + 1, :) - p(i, :)) / len;
    for n = 1:size(q, 1) - 1
        v = q(n:n + 1, :) - p(i, :);
        t = v * e.';
        tf = tf || all(abs(v * [-e(2); e(1)]) < 1) && min(max(t), len) - max(min(t), 0) > 1;
    end
end
end
