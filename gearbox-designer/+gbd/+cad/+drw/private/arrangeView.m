function [view, D, M] = arrangeView(view, D, M, cuts, s, R, lang)
%ARRANGEVIEW Dimensions, datums, frames and letters round one view, without overlap.
%   [view, D, M] = arrangeView(view, D, M, cuts, s, R, lang)
%     view   of gbd.cad.drw.viewsOf; D its dimensions (dimsOf), M its marks (annotate)
%     cuts   the sections cut in this view: struct array with letter, h (its place, mm of the
%            part) and way (1 seen to the right, -1 to the left)
%     s      the scale, R the drawing rules (sizes R.mm), lang 'tr' or 'en'
%   All places come back in mm on the sheet from the origin of the view:
%     view   scale, box (everything that belongs to the view), cuts (with line, arrows and
%            letters), label (elements), labelBox
%     D      line (the path drawn), tips (the points of the arrows), inside (arrows between the
%            extension lines), ext (rows [x1 y1 x2 y2]), textAt (the middle of the text),
%            turned (true for a text read from the right), offset (of the line from point a)
%     M      prims, at (lower left corner), leader (path, the arrow at its end; [] for a
%            datum), box, ext (an extension line drawn for it), items (where each frame and
%            the roughness sign stand)
%
%   One way of placing for everything: a sign has a list of places, each with a price. What
%   lies on another sign or on the part costs most, a crossing less, distance least; the
%   cheapest is taken and stands in the way of the next. The dimensions across the part come
%   first, then the rows beside the view from the shortest to the longest, each with the datum
%   it carries, last the frames, which can go anywhere on a line of their own.

mm = R.mm;
h = mm.text_dim;
AIR = 1.2;                                 % mm between a dimension line and its text
PAD = 0.8;                                 % mm kept free round a text or a frame
PRICE = struct('on', 100, 'line', 60, 'dimExt', 30, 'leadDim', 25, 'leadExt', 4, 'throughPart', 40);
[DIM, EXT, LEAD] = deal(1, 2, 3);

mask = view.mask * s;
faces = zeros(0, 4);                       % the cut faces as boxes, the edges as lines: what lies
for polygon = view.hatch                   % in the way of a sign inside a hollow part
    faces(end + 1, :) = [min(polygon{1}, [], 1), max(polygon{1}, [], 1)] * s; %#ok<AGROW>
end
edges = view.outline(strcmp({view.outline.type}, 'line') & strcmp({view.outline.style}, 'visible'));
edges = reshape(cell2mat(arrayfun(@(e) reshape(e.p.', 1, 4), edges, 'UniformOutput', false)), 4, []).' * s;
X = [min(mask(:, 1:2), [], 1), max(mask(:, 3:4), [], 1)];
box = X + [-1 -1 1 1] * 3;                 % the centre lines reach beyond the part
B = zeros(0, 4);                           % texts and signs
Q = zeros(0, 4);                           % dimension lines, as thin boxes
G = zeros(0, 5);                           % lines [x1 y1 x2 y2 kind]
view.scale = s;
view.cuts = cutLines(cuts);

if ~isempty(D)
    on = cellfun(@(p) isscalar(p) && any(strcmp(p, {'on', 'bore'})), {D.place});
    len = [D.nominal];
    v = strcmp({D.dir}, 'v');
    in = cellfun(@(p) strcmp(p{1}, 'in'), {D.place});
    for k = inOrder(on, len)
        placeDim(k);
    end
    datum = strcmp({M.kind}, 'datum');
    atEnd = arrayfun(@(m) m.dim == 0 && ~isempty(m.targets) && min(abs(m.targets(1) * s - X([1 3]))) < 1e-3, M);
    for k = find(datum & (atEnd | ismember([M.dim], find(on))))
        placeDatum(k);
    end
    for k = [inOrder(in, len), inOrder(v & ~on & ~in, len)]
        placeDim(k);
        for own = find(datum & [M.dim] == k)
            placeDatum(own);               % at once, so that the next dimension keeps clear of it
        end
    end
    for k = inOrder(~v & ~on & ~in, len)
        placeDim(k);
    end
    for k = find(datum & [M.dim] == 0 & ~atEnd)
        placeDatum(k);
    end
end
frames = find(strcmp({M.kind}, 'frame'));
% the ones with the least choice first: on an axis, on a face, on a cylinder, a mere text
[~, order] = sort(arrayfun(@(k) 1 * (M(k).dim == 0 || M(k).onExt) + isempty(M(k).stubs) + ~isempty(M(k).text), frames));
for k = frames(order)
    if M(k).dim > 0 && ~M(k).onExt
        placeOnAxis(k);
    else
        placeFrames(k);
    end
end
placeLabel();
view.box = box;

% ---------------------------------------------------------------- dimensions

    function placeDim(k)
        d = D(k);
        best = struct('cost', Inf);
        for j = 1:numel(d.place)
            base = 12 * (j - 1);
            switch d.place{j}
                case 'on'
                    if strcmp(d.kind, 'radius')
                        try1(radiusPlaces(d));
                    else
                        try1(acrossPlaces(d, base));
                    end
                case 'bore'
                    try1(borePlaces(d));
                case 'in'
                    for level = d.at
                        try1(rowPlaces(d, 'in', level * s, 2 * abs(level - d.at(1)) * s / 10));
                    end
                otherwise
                    for row = 1:14
                        if best.cost <= base + row
                            break
                        end
                        try1(rowPlaces(d, d.place{j}, row, base + row));
                    end
            end
        end
        for f = {'line', 'tips', 'inside', 'ext', 'textAt', 'turned', 'offset'}
            D(k).(f{1}) = best.(f{1});
        end
        B(end + 1, :) = best.text;
        stroke = [best.line(1:end - 1, :), best.line(2:end, :)];
        Q = [Q; thin(stroke)];
        G = [G; stroke, repmat(DIM, size(stroke, 1), 1); best.ext, repmat(EXT, size(best.ext, 1), 1)];
        grow([best.text; stroke; best.ext]);

        function try1(list)
            for c = list
                if c.cost >= best.cost
                    continue
                end
                q = [c.line(1:end - 1, :), c.line(2:end, :)];
                c.cost = c.cost + priceOf(c.text, ~any(strcmp(c.where, {'in', 'bore'})), q, c.ext);
                if strcmp(c.where, 'in')   % not on the hatched face
                    xy = c.text([1 2; 3 2; 1 4; 3 4]);
                    xy(end + 1, :) = mean(xy); %#ok<AGROW>
                    for face = view.hatch
                        c.cost = c.cost + PRICE.on / 2 * any(inpolygon(xy(:, 1), xy(:, 2), ...
                            face{1}(:, 1) * s, face{1}(:, 2) * s));
                    end
                elseif strcmp(c.where, 'bore')
                    c.cost = c.cost + inPart(c.text);
                elseif ~strcmp(c.where, 'on')
                    c.cost = c.cost + 8 * nnz(ahead(c.where) > c.span(1) & ahead(c.where) < c.span(2)) ...
                        + 6 * nnz(segHit(c.ext, faces));     % rather from the side it lies on
                end
                if ~any(strcmp(c.where, {'on', 'bore'}))
                    c.cost = c.cost + PRICE.line * nnz(boxHit(thin(q), Q)) ...
                        + PRICE.on * nnz(boxHit(thin(q), mask)) * ~strcmp(c.where, 'in');
                end
                if c.cost < best.cost
                    best = c;
                end
            end
        end
    end

    function m = ahead(where)
        % where the extension lines of the dimensions still to come will run on that side
        m = zeros(1, 0);
        for e = D(cellfun(@isempty, {D.line}) & cellfun(@(p) strcmp(p{1}, where), {D.place}))
            i = 1 + strcmp(e.dir, 'v');
            m = [m, [e.a(1, i), e.b(1, i)] * s]; %#ok<AGROW>
        end
    end

    function list = rowPlaces(d, where, row, price)
        % a dimension line in a row beside the view, or at a height inside it
        isV = strcmp(d.dir, 'v');
        [a, b] = deal(d.a(1, :), d.b(1, :));
        if strcmp(where, 'right')
            [a, b] = deal(d.a(end, :), d.b(end, :));
        end
        if isV                             % along the size m, across it n: the text stands at +n
            m = [a(2), b(2)] * s;
            n = -[a(1), b(1)] * s;
        else
            m = [a(1), b(1)] * s;
            n = [a(2), b(2)] * s;
        end
        if strcmp(where, 'in')
            at = row;
            n = n * (1 - 2 * (at * sum(n, 'omitnan') < 0));
        else
            edge = struct('above', X(4), 'below', X(2), 'left', -X(1), 'right', -X(3));
            side = 1 - 2 * any(strcmp(where, {'below', 'right'}));
            at = edge.(where) + side * (mm.dim_first + (row - 1) * mm.dim_next);
        end
        L = m(2) - m(1);
        w = gbd.cad.drw.textWidth(d.text, h);
        inside = L >= 2 * mm.arrow_length + 2;
        tail = 2 * mm.arrow_length * ~inside;
        ext = zeros(0, 4);
        for j = 1:2
            if ~isnan(n(j)) && abs(n(j) - at) > 1e-6
                way = sign(at - n(j));
                ext(end + 1, :) = [m(j), n(j) + way * 0.6, m(j), at + way * mm.ext_over]; %#ok<AGROW>
            end
        end
        list = [];
        for mode = 1:3
            switch mode
                case 1
                    if w > L - 0.6
                        continue
                    end
                    t = mean(m) - w / 2;
                    line = [m(1) - tail, m(2) + tail];
                    more = 0;
                case 2
                    t = m(2) + 1.5;
                    line = [m(1) - tail, max(m(2) + tail, t + w)];
                    more = 1.5;
                case 3
                    t = m(1) - 1.5 - w;
                    line = [min(m(1) - tail, t), m(2) + tail];
                    more = 1.7;
            end
            c = struct('cost', price + more, 'where', where, 'line', [line(:), [at; at]], 'tips', [m(:), [at; at]], ...
                'inside', inside, 'ext', ext, 'textAt', [t + w / 2, at + AIR + h / 2], 'turned', isV, ...
                'offset', at - n(1), 'text', [t - PAD, at + 0.15, t + w + PAD, at + AIR + 1.1 * h], 'span', [t, t + w]);
            if isV
                turn = @(p) [-p(:, 2), p(:, 1)];
                c.line = turn(c.line);
                c.tips = turn(c.tips);
                c.textAt = turn(c.textAt);
                c.ext = [-c.ext(:, 2), c.ext(:, 1), -c.ext(:, 4), c.ext(:, 3)];
                c.text = [-c.text(4), c.text(1), -c.text(2), c.text(3)];
            end
            list = [list, c]; %#ok<AGROW>
        end
    end

    function list = acrossPlaces(d, base)
        % a diameter across the part, its text on the line beyond the edge
        w = gbd.cad.drw.textWidth(d.text, h);
        r = d.b(1, 2) * s;
        inside = 2 * r >= 2 * mm.arrow_length + 4;
        list = [];
        for j = 1:numel(d.at)
            x = d.at(j) * s;
            for up = [1 -1]
                for lift = 0:3:45
                    y = up * (r + 1.5 + 2 * mm.arrow_length * ~inside + lift);
                    t = sort([y, y + up * w]);
                    c = struct('cost', base + 0.12 * lift + 0.6 * (j - 1) + 4 * (up < 0), 'where', 'on', ...
                        'line', [x, -up * (r + 2 * mm.arrow_length * ~inside); x, y + up * w], 'tips', [x, -r; x, r], ...
                        'inside', inside, 'ext', zeros(0, 4), 'textAt', [x - AIR - h / 2, mean(t)], 'turned', true, ...
                        'offset', 0, 'text', [x - AIR - 1.1 * h, t(1) - PAD, x - 0.15, t(2) + PAD], 'span', t);
                    list = [list, c]; %#ok<AGROW>
                end
            end
        end
    end

    function list = borePlaces(d)
        % a diameter across the bore it measures, its text beside the line inside the bore
        w = gbd.cad.drw.textWidth(d.text, h);
        y = [d.a(1, 2), d.b(1, 2)] * s;
        list = [];
        for j = 1:numel(d.at)
            x = d.at(j) * s;
            for t0 = [y(2) - 4 - w, y(1) + 4, mean(y) - w / 2]
                c = struct('cost', 0.5 * (j - 1) + 0.05 * (y(2) - t0) + PRICE.on * (t0 < y(1) + 1), 'where', 'bore', ...
                    'line', [x, y(1); x, y(2)], 'tips', [x, y(1); x, y(2)], 'inside', true, 'ext', zeros(0, 4), ...
                    'textAt', [x - AIR - h / 2, t0 + w / 2], 'turned', true, 'offset', 0, ...
                    'text', [x - AIR - 1.1 * h, t0 - PAD, x - 0.15, t0 + w + PAD], 'span', [t0, t0 + w]);
                list = [list, c]; %#ok<AGROW>
            end
        end
    end

    function list = radiusPlaces(d)
        % a radius: the arrow on the arc, the text on a shelf outside
        w = gbd.cad.drw.textWidth(d.text, h);
        c0 = d.a * s;
        r = d.nominal * s;
        mid = atan2d(d.b(2) - d.a(2), d.b(1) - d.a(1));
        list = [];
        for turn = [40 -40 55 -55 25 -25 70 -70]       % clear of the centre lines
            q = mid + turn;
            for far = 8:4:28
                e = [cosd(q), sind(q)];
                tip = c0 + r * e;
                elbow = tip + far * e;
                way = 1 - 2 * (e(1) < 0);
                t = elbow(1) + way * [1, 1 + w];
                list = [list, struct('cost', 0.02 * abs(abs(turn) - 40) + 0.1 * far, 'where', 'on', ...
                    'line', [t(2), elbow(2); elbow; tip], 'tips', tip, 'inside', false, 'ext', zeros(0, 4), ...
                    'textAt', [mean(t), elbow(2) + AIR + h / 2], 'turned', false, 'offset', far, ...
                    'text', [min(t) - PAD, elbow(2) + 0.15, max(t) + PAD, elbow(2) + AIR + 1.1 * h], 'span', sort(t))]; %#ok<AGROW>
            end
        end
    end

% ---------------------------------------------------------------- datums

    function placeDatum(k)
        m = M(k);
        spots = zeros(0, 6);               % x, y, direction, price, edge of the part it is led out
                                           % from, length by which its line is longer
        beside = zeros(1, 0);              % the extension lines still to come on that side
        if m.dim > 0 && ~isempty(D(m.dim).tips)
            q = D(m.dim).tips;
            for longer = 0:3:30
                spots = [spots; q(1, :), 270, 0.4 * longer, NaN, longer; ...
                    q(2, :), 90, 1 + 0.4 * longer, NaN, longer]; %#ok<AGROW>
            end
            if q(1) > X(3)
                beside = ahead('right');
            elseif q(1) < X(1)
                beside = ahead('left');
            end
        else
            for t = m.targets.'
                spots(end + 1, :) = [t(1:2).' * s, atan2d(t(4), t(3)), 0.02 * size(spots, 1), NaN, 0]; %#ok<AGROW>
            end
            for t = m.stubs.'
                for far = 6:4:50
                    spots(end + 1, :) = [t(1) * s, t(2) * s + t(3) * far, 90 - 90 * t(4), 3 + 0.2 * far, t(2) * s, 0]; %#ok<AGROW>
                end
            end
        end
        best = Inf;
        for q = spots.'
            % the box of gbd.cad.drw.datumSymbol: 3.5 h from the surface, 2h across
            way = round([cosd(q(3)), sind(q(3))]);
            far = 3.5 * h + q(6);
            b = [q(1:2).' + min(far * way, 0) - h * (way == 0), q(1:2).' + max(far * way, 0) + h * (way == 0)];
            if q(6) > 0                    % of a longer one the square alone keeps others away
                b = [q(1:2).' + min(far * way, (far - 2 * h) * way) - h * (way == 0), ...
                    q(1:2).' + max(far * way, (far - 2 * h) * way) + h * (way == 0)];
            end
            e = zeros(0, 4);
            if ~isnan(q(5))
                up = sign(q(2) - q(5));
                e = [q(1), q(5) + up * 0.6, q(1), q(2) + up * 5];
            end
            % the edge the sign stands on is no obstacle
            c = b + 0.4 * [max(way, 0), min(way, 0)];
            cost = q(4) + priceOf(c, true, zeros(0, 4), e) + 20 * nnz(beside > c(2) & beside < c(4));
            if q(6) > 0
                stem = [q(1:2).', q(1:2).' + (far - 2 * h) * way];
                cost = cost + leaderPrice(stem, true, 0) ...
                    + PRICE.leadExt * nnz(beside > min(stem([2 4])) & beside < max(stem([2 4])));
            end
            if cost < best
                best = cost;
                [M(k).at, M(k).box, M(k).ext, M(k).way, M(k).stem] = deal(q(1:2).', b, e, q(3), 0.8 * h + q(6));
            end
        end
        M(k).prims = gbd.cad.drw.datumSymbol(m.letter, M(k).at(1), M(k).at(2), h, M(k).way, M(k).stem);
        B(end + 1, :) = M(k).box;
        G = [G; M(k).ext, repmat(EXT, size(M(k).ext, 1), 1)];
        if M(k).stem > h
            far = 0.7 * h + M(k).stem;
            G(end + 1, :) = [M(k).at, M(k).at + far * [cosd(M(k).way), sind(M(k).way)], LEAD];
        end
        grow([M(k).box; M(k).ext]);
    end

% ---------------------------------------------------------------- frames

    function [p, items, W, H, first] = blockOf(m)
        % the frames above each other and the roughness sign on top, their lower left corner at
        % the origin; W, H the size, first the width of the lowest frame
        p = gbd.cad.drw.prim();
        items = zeros(0, 2);
        [W, H] = deal(0);
        first = NaN;
        if ~isempty(m.text)
            w = gbd.cad.drw.textWidth(m.text, h);
            first = w + 1;
            p = [gbd.cad.drw.prim('text', [0.5, AIR], m.text, h, 'lb', 'lw', mm.line_thin), ...
                gbd.cad.drw.prim('line', [0 0; first 0], 'layer', 'leader', 'lw', mm.line_thin)];
            [W, H] = deal(first, AIR + 1.3 * h);
        end
        for f = reshape(m.frames, 1, [])
            [q, w] = gbd.cad.drw.frame(cellsOf(f, lang), 0, H, h);
            p = [p, q]; %#ok<AGROW>
            items(end + 1, :) = [0, H]; %#ok<AGROW>
            if isnan(first)
                first = w;
            end
            W = max(W, w);
            H = H + 2 * h;
        end
        if ~isempty(m.Ra)
            x = 1.4 * h / tand(60) + 0.6;
            [q, w] = gbd.cad.drw.surfaceSymbol(m.Ra.Ra, x, H, h, lang);
            if isnan(first)                % without a frame: a shelf under the sign
                first = w + 1.2;
                q = [q, gbd.cad.drw.prim('line', [0 0; first 0], 'layer', 'leader', 'lw', mm.line_thin)];
            end
            p = [p, q];
            items(end + 1, :) = [x, H];
            W = max(W, w + 1.2);
            H = H + 3 * h + 0.4;
        end
    end

    function placeOnAxis(k)
        % frames of an axis: their leader goes on from the dimension line of the diameter
        [p, items, W, H, first] = blockOf(M(k));
        d = D(M(k).dim);
        inner = strcmp(d.place{1}, 'bore');
        x = d.tips(1, 1);
        best = Inf;
        for up = [1 -1]
            y0 = max(up * d.line(:, 2));
            tip = [x, up * max(up * d.tips(:, 2))];
            for far = 3:2:60 + 60 * inner
                for way = [4 -4 12 -12 20 -20 28 -28]
                    y = up * (y0 + far) - H * (up < 0);
                    x0 = x + way - W * (way < 0);
                    b = [x0, y, x0 + W, y + H];
                    lead = [x, y + h; tip];
                    end1 = [x0 + first * (way < 0), y + h];
                    q = [end1, lead(1, :); lead(1, :), lead(2, :)];
                    cost = 0.15 * far + 2 * (up < 0) + 0.5 * (way < 0) + 0.15 * abs(way) + growth(b);
                    if cost >= best
                        continue
                    end
                    fat = b + [-1 -1 1 1] * PAD;
                    cost = cost + priceOf(fat, ~inner, zeros(0, 4), zeros(0, 4)) ...
                        + leaderPrice(q(1, :), inner, 0) + leaderPrice([x, y + h, x, up * y0], inner, 0);
                    if inner
                        cost = cost + inPart(fat);
                    end
                    if cost < best
                        best = cost;
                        keep(k, p, items, [x0, y], b, [end1; lead]);
                    end
                end
            end
        end
        commit(k);
    end

    function placeFrames(k)
        m = M(k);
        [p, items, W, H, first] = blockOf(m);
        [T, stubs] = targetsOf(m);
        inner = m.dim > 0 && strcmp(D(m.dim).place{1}, 'bore');
        for j = 1:size(T, 1)               % clear of the dimension lines, and of texts on its own line
            % (a face is met from the side: 2 mm will do)
            T(j, 5) = T(j, 5) + 90 * (distance(T(j, 1:2), G(G(:, 5) == DIM, 1:4)) < 4 - 2 * (T(j, 3) ~= 0));
            if T(j, 6) > 0
                e = stubs(T(j, 6), 1:4);
                T(j, 5) = T(j, 5) + PRICE.on * nnz(segHit(e, B)) + PRICE.dimExt * nnz(segCross(e, G(G(:, 5) == DIM, 1:4)));
            end
        end
        % every place of the block on a grid round what is drawn
        far = 48;
        [gx, gy] = meshgrid(box(1) - far - W:3:box(3) + far, box(2) - far - H:3:box(4) + far);
        P = [gx(:), gy(:), gx(:) + W, gy(:) + H];
        fat = P + [-1 -1 1 1] * PAD;
        part = mask + [-1 -1 1 1] * 1.5;
        lines = G(:, 1:4);
        if inner                           % a bore no line leads out of: also inside the part
            part = faces;
            lines = [lines; edges];
        end
        free = ~any(boxHit(fat, [B; Q; part]), 2);
        [P, fat] = deal(P(free, :), fat(free, :));
        free = ~any(segHit(lines, fat), 1).';
        P = P(free, :);
        away = @(b) max(0, box(1) - b(:, 1)) + max(0, b(:, 3) - box(3)) + max(0, box(2) - b(:, 2)) + max(0, b(:, 4) - box(4));
        base = 0.35 * away(P);
        best = Inf;
        for t = T.'
            % from the left or the right end of the lowest frame
            y = P(:, 2) + h * ~isempty(m.frames);
            for right = [false true]
                x = P(:, 1) + first * right;
                v = t(1:2).' - [x, y];
                len = hypot(v(:, 1), v(:, 2));
                out = (1 - 2 * right) * v(:, 1) < -2;
                if any(t(3:4))
                    out = out & -(v * t(3:4)) > 0.3 * len;
                end
                if right && W > first      % the roughness sign reaches over the end of the frame
                    out = out & v(:, 2) < 0.3 * len;
                end
                cost = base + (0.12 + 0.18 * inner) * len + t(5) + 1e6 * ~out + 1e6 * (len < 7);
                near = find(cost < best);
                [~, first1] = mink(cost(near), 250);
                near = near(first1);
                if isempty(near)
                    continue
                end
                [c, j] = min(cost(near) + leaderPrice([x(near), y(near), repmat(t(1:2).', numel(near), 1)], inner, 1.2 * m.onExt));
                if c < best
                    best = c;
                    i = near(j);
                    keep(k, p, items, P(i, 1:2), P(i, :), [x(i), y(i); t(1:2).']);
                    M(k).ext = stubs(stubs(:, 5) == t(6), 1:4);
                end
            end
        end
        if isinf(best)                     % no place at all: beside everything, and it will show
            q = [box(3) + 3, box(4) - H];
            keep(k, p, items, q, [q, q + [W H]], [q + [0 h]; T(1, 1:2)]);
        end
        commit(k);
    end

    function [T, stubs] = targetsOf(m)
        % rows [x y nx ny price stub] of the points a leader may go to; stubs the lines
        % [x1 y1 x2 y2 number] that extend the surface to them
        T = zeros(0, 6);
        stubs = zeros(0, 5);
        if m.onExt && m.dim > 0 && ~strcmp(D(m.dim).place{1}, 'bore')
            for e = D(m.dim).ext.'
                edge = [X(1), X(3)];
                to = D(m.dim).tips(1, 1);
                [~, j] = min(abs(edge - to));
                for f = [3.5 5 2 14 22 30 38 46 54]          % between the rows of dimensions
                    if f < abs(to - edge(j)) - 3.9
                        T(end + 1, :) = [edge(j) + f * sign(to - edge(j)), e(2), 0, 0, 0.1 * f, 0]; %#ok<AGROW>
                    end
                end
            end
            return
        end
        for t = m.targets.'
            T(end + 1, :) = [t(1:2).' * s, t(3:4).', 0.05 * size(T, 1), 0]; %#ok<AGROW>
        end
        for t = m.stubs.'
            for far = [5 9 13 17 21 25]
                n = size(stubs, 1) + 1;
                stubs(n, :) = [t(1) * s, t(2) * s + t(3) * 0.6, t(1) * s, t(2) * s + t(3) * (far + 2), n];
                T(end + 1, :) = [t(1) * s, t(2) * s + t(3) * far, t(4), 0, 3 + 0.1 * far, n]; %#ok<AGROW>
            end
        end
    end

    function keep(k, p, items, at, b, leader)
        [M(k).prims, M(k).items, M(k).at, M(k).box, M(k).leader, M(k).ext] = ...
            deal(moved(p, at), items + at, at, b, leader, zeros(0, 4));
    end

    function commit(k)
        q = [M(k).leader(1:end - 1, :), M(k).leader(2:end, :)];
        B(end + 1, :) = M(k).box + [-1 -1 1 1] * PAD / 2;
        G = [G; q, repmat(LEAD, size(q, 1), 1); M(k).ext, repmat(EXT, size(M(k).ext, 1), 1)];
        grow([M(k).box; q; M(k).ext]);
    end

% ---------------------------------------------------------------- the cut and the name

    function list = cutLines(cuts)
        list = struct('letter', {}, 'line', {}, 'arrows', {}, 'letters', {});
        for c = cuts
            x = c.h * s;
            y = [X(2) - 9, X(4) + 9];
            ends = [y(1) + 3, y(2) - 3];
            tail = x - c.way * 10;
            q = struct('letter', c.letter, 'line', [x y(1); x y(2)], ...
                'arrows', [tail, ends(1), x, ends(1); tail, ends(2), x, ends(2)], ...
                'letters', [tail - c.way * 3.5, ends(1); tail - c.way * 3.5, ends(2)]);
            list(end + 1) = q; %#ok<AGROW>
            for j = 1:2
                xx = sort([x, q.letters(j, 1) - c.way * 2.5]);
                B(end + 1, :) = [xx(1), ends(j) - 3.2, xx(2), ends(j) + 3.2]; %#ok<AGROW>
            end
            G = [G; x, y(1), x, X(2), DIM; x, X(4), x, y(2), DIM]; %#ok<AGROW>
            grow([B(end - 1:end, :); x, y(1), x, y(2)]);
        end
    end

    function placeLabel()
        view.label = gbd.cad.drw.prim();
        view.labelBox = zeros(0, 4);
        text = view.(['label_' lang]);
        if isempty(text)
            return
        end
        if view.turn ~= 0
            text = sprintf('%s (%s)', text, sprintf(gbd.ui.str('drwsheet_turned', lang), ...
                gbd.cad.drw.fmtValue(round(abs(view.turn), 1), lang)));
        end
        H = mm.text_title;
        w = gbd.cad.drw.textWidth(text, H);
        best = Inf;
        for y = X(4) + 4:2:box(4) + 4
            for x = mean(X([1 3])) + [0 -10 10 -20 20 -35 35 -50 50]
                b = [x - w / 2 - 1, y - 1.5, x + w / 2 + 1, y + 1.3 * H];
                cost = 0.3 * (y - X(4)) + 0.12 * abs(x - mean(X([1 3]))) + priceOf(b, true, zeros(0, 4), zeros(0, 4)) + growth(b);
                if cost < best
                    best = cost;
                    view.label = gbd.cad.drw.prim('text', [x, y], text, H, 'cb', 'layer', 'note', 'lw', mm.line_thin);
                    view.labelBox = b;
                end
            end
        end
        B(end + 1, :) = view.labelBox;
        grow(view.labelBox);
    end

% ---------------------------------------------------------------- prices

    function c = priceOf(b, onPart, dims, ext)
        % what a sign in the boxes b costs with its dimension and extension lines
        c = PRICE.on * (nnz(boxHit(b, [B; Q])) + nnz(segHit(G(:, 1:4), b)));
        if onPart
            c = c + PRICE.on * nnz(boxHit(b, mask));
        end
        lines = [dims; ext];
        if ~isempty(lines)
            c = c + PRICE.on * nnz(segHit(lines, B));
        end
        if ~isempty(G)
            if ~isempty(dims)
                c = c + PRICE.line * nnz(segCross(dims, G(G(:, 5) == DIM, 1:4))) ...
                    + PRICE.dimExt * nnz(segCross(dims, G(G(:, 5) == EXT, 1:4)));
            end
            if ~isempty(ext)
                c = c + PRICE.dimExt * nnz(segCross(ext, G(G(:, 5) == DIM, 1:4)));
            end
        end
    end

    function c = inPart(b)
        % what a sign inside a hollow part costs: cut faces and edges are in its way
        c = PRICE.on * (nnz(boxHit(b, faces)) + nnz(segHit(edges, b)));
    end

    function c = leaderPrice(q, inner, air)
        % what the lines q, one a row, cost on their way; inner true for one that has to start
        % inside the part, air the distance [mm] it keeps from the part
        if inner
            c = PRICE.throughPart / 4 * sum(segHit(shorter(q), faces), 2);
        else
            c = PRICE.throughPart * sum(segHit(shorter(q), mask + [-1 -1 1 1] * air), 2);
        end
        c = c + PRICE.on * sum(segHit(q, B), 2);
        if ~isempty(G)
            c = c + PRICE.leadDim * sum(segCross(q, G(G(:, 5) == DIM, 1:4)), 2) ...
                + PRICE.leadExt * sum(segCross(q, G(G(:, 5) == EXT, 1:4)), 2) ...
                + PRICE.line * sum(segCross(q, G(G(:, 5) == LEAD, 1:4)), 2);
        end
    end

    function c = growth(b)
        c = 0.35 * (max(0, box(1) - b(1)) + max(0, b(3) - box(3)) + max(0, box(2) - b(2)) + max(0, b(4) - box(4)));
    end

    function grow(q)
        if ~isempty(q)
            x = q(:, [1 3]);
            y = q(:, [2 4]);
            box = [min([box(1); x(:)]), min([box(2); y(:)]), max([box(3); x(:)]), max([box(4); y(:)])];
        end
    end
end

function q = shorter(q)
% Lines, one a row, without the last 0.3 mm, where they touch the part.
v = q(:, 3:4) - q(:, 1:2);
q(:, 3:4) = q(:, 3:4) - 0.3 * v ./ hypot(v(:, 1), v(:, 2));
end

function b = thin(q)
% Lines along the axes as boxes 1 mm thick, a little shorter so that two in a row may meet.
q = q(abs(q(:, 1) - q(:, 3)) < 1e-9 | abs(q(:, 2) - q(:, 4)) < 1e-9, :);
b = [min(q(:, [1 3]), [], 2), min(q(:, [2 4]), [], 2), max(q(:, [1 3]), [], 2), max(q(:, [2 4]), [], 2)];
flat = abs(q(:, 2) - q(:, 4)) < 1e-9;
b = b + [0.1 * flat - 0.5 * ~flat, 0.1 * ~flat - 0.5 * flat, -0.1 * flat + 0.5 * ~flat, -0.1 * ~flat + 0.5 * flat];
end

function d = distance(p, q)
% From a point to the nearest of the lines q, Inf without any.
v = q(:, 3:4) - q(:, 1:2);
t = max(0, min(1, sum((p - q(:, 1:2)) .* v, 2) ./ sum(v.^2, 2)));
r = q(:, 1:2) + t .* v - p;
d = min([Inf; hypot(r(:, 1), r(:, 2))]);
end

function k = inOrder(which, len)
% The places of the marked ones, the shortest first.
k = find(which);
[~, order] = sort(len(k));
k = k(order);
end
