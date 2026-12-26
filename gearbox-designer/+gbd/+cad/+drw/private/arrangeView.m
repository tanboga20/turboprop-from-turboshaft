function [view, D, M] = arrangeView(view, D, M, cuts, zooms, s, R, lang, tight)
%ARRANGEVIEW Dimensions, datums, frames and letters round one view, without overlap.
%   [view, D, M] = arrangeView(view, D, M, cuts, zooms, s, R, lang, tight)
%     view   of gbd.cad.drw.viewsOf; D its dimensions (dimsOf), M its marks (annotate)
%     cuts   the sections cut in this view: struct array with letter, h (its place, mm of the
%            part) and way (1 seen to the right, -1 to the left)
%     zooms  the details enlarged elsewhere: struct array with letter and box [h0 v0 h1 v1]
%     s      the scale, R the drawing rules (sizes R.mm), lang 'tr' or 'en'
%     tight  how dear it is to make the view wider and higher, [1 1] as a rule; a third value of 1
%            gives a dimension that carries a datum or frames a row of its own beside the view,
%            where they do not meet the line of another one
%   All places come back in mm on the sheet from the origin of the view:
%     view   scale, box (everything that belongs to the view), cuts (with line, arrows and
%            letters), label (elements), labelBox, zooms (elements: a circle and its letter)
%     D      line (the path drawn), tips (the points of the arrows), inside (arrows between the
%            extension lines), ext (rows [x1 y1 x2 y2]), textAt (the middle of the text),
%            turned (true for a text read from the right), offset (of the line from point a)
%     M      prims, at (lower left corner), leader (path, the arrow at its end; [] for a
%            datum), box, ext (an extension line drawn for it), items (where each frame and
%            the roughness sign stand), inner (true for one inside a hollow part)
%
%   One way of placing for everything: a sign has a list of places, each with a price. What
%   lies on another sign or on the part costs most, a crossing less, distance least; the
%   cheapest is taken and stands in the way of the next. The dimensions across the part come
%   first, then the rows beside the view from the shortest to the longest, each with the datum
%   it carries, last the frames, which can go anywhere on a line of their own. What still runs
%   into something then is taken away and placed anew among all the others, a few times over;
%   two that only stand in each other's way are placed anew together.
%   The name of a section stands above all of it. The balloons of an assembly come before the
%   rest, next to the view (gbd.cad.drw.balloons); the rows of dimensions start outside them.

mm = R.mm;
h = mm.text_dim;
AIR = 1.2;                                 % mm between a dimension line and its text
PAD = 0.8;                                 % mm kept free round a text or a frame
PRICE = struct('on', 100, 'line', 60, 'dimExt', 30, 'leadDim', 45, 'leadExt', 8, 'overPart', 12, 'cutFace', 50, ...
    'corner', 4, 'near', 40, 'chain', 6);
SWEEPS = 4;                                % how often what is in trouble is placed anew
[DIM, EXT, LEAD] = deal(1, 2, 3);

mask = view.mask * s;
faces = zeros(0, 4);                       % the cut faces as boxes, the edges as lines: what lies
for polygon = view.hatch                   % in the way of a sign inside a hollow part
    faces(end + 1, :) = [min(polygon{1}, [], 1), max(polygon{1}, [], 1)] * s; %#ok<AGROW>
end
rims = cellfun(@(q) [q, circshift(q, -1)] * s, view.hatch, 'UniformOutput', false);
rims = [zeros(0, 4); vertcat(rims{:})];    % the edges of the cut faces
edges = view.outline(strcmp({view.outline.type}, 'line') & strcmp({view.outline.style}, 'visible'));
edges = reshape(cell2mat(arrayfun(@(e) reshape(e.p.', 1, 4), edges, 'UniformOutput', false)), 4, []).' * s;
X = [min(mask(:, 1:2), [], 1), max(mask(:, 3:4), [], 1)];
chains = view.outline(strcmp({view.outline.type}, 'line') & strcmp({view.outline.style}, 'centre'));
chains = reshape(cell2mat(arrayfun(@(e) reshape(e.p.', 1, 4), chains, 'UniformOutput', false)), 4, []).' * s;
for c = cuts                               % the lines of the cuts cross the view as well
    chains(end + 1, :) = [c.h * s, X(2), c.h * s, X(4)]; %#ok<AGROW>
end
first0 = X + [-1 -1 1 1] * 3;              % the centre lines reach beyond the part
box = first0;
% what is placed, with the number of its owner in the last column: a dimension, a mark after
% the dimensions, 0 for the cut lines, -1 for the name
B = zeros(0, 5);                           % texts and signs
Q = zeros(0, 5);                           % dimension lines, as thin boxes
G = zeros(0, 6);                           % lines [x1 y1 x2 y2 kind]
taken = zeros(0, 5);                       % all of an owner in one box
me = 0;
view.scale = s;
view.cuts = cutLines(cuts);
outer = X;                                 % where the rows of dimensions start
acrossAt = nan(1, numel(D));               % the place of a diameter drawn across the part
balloon = find(strcmp({M.kind}, 'balloon'));
if ~isempty(balloon)
    placeBalloons(balloon);
    outer([2 4]) = box([2 4]);
end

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
settle(1:numel(D));                        % before the frames take the room beside them
for k = freedom(find(strcmp({M.kind}, 'frame')))
    placeMark(k);
end
settle([1:numel(D), numel(D) + setdiff(1:numel(M), balloon)]);
placeZooms();
placeLabel();
view.box = box;
for i = 1:numel(view.cuts)                 % the line of a cut is interrupted for a text
    view.cuts(i).line = interrupted(view.cuts(i).line, B(:, 1:4));
end

% ---------------------------------------------------------------- what is placed

    function settle(owners)
        % what runs into something is taken away and placed anew among the others, until nothing
        % moves any more
        stuck = false(size(owners));       % what has no better place
        for sweep = 1:SWEEPS
            [~, worst] = sort(arrayfun(@trouble, owners), 'descend');
            moves = 0;
            for next = worst               % a name of its own: i is shared with what anew calls
                owner = owners(next);
                before = trouble(owner);
                if stuck(next) || before < PRICE.dimExt
                    continue
                end
                moves = moves + 1;
                was = B(B(:, end) == owner, :);
                anew(owner);
                if ~isequal(was, B(B(:, end) == owner, :))
                    stuck(:) = false;      % it has moved: others may have a better place now
                end
                stuck(next) = trouble(owner) > before - 1;
            end
            if moves == 0
                break
            end
        end
        for owner = owners
            for other = inWay(owner)
                before = trouble(owner);
                if before < PRICE.on
                    break
                end
                before = before + trouble(other);
                was = {B, Q, G, taken, box, D, M, acrossAt};
                for pair = {[other, owner], [owner, other]}
                    now = sum(arrayfun(@trouble, anew(pair{1})));
                    if now < before - 1
                        break
                    end
                    [B, Q, G, taken, box, D, M, acrossAt] = was{:};
                end
            end
        end
    end

    function list = anew(list)
        % the owners of the list are taken away and placed again, one after the other, each
        % dimension with the marks that hang on it and are there already; list is then all of them
        hangs = arrayfun(@(o) find([M.dim] == o & ismember(numel(D) + (1:numel(M)), B(:, end))), list, ...
            'UniformOutput', false);
        first = list;
        list = unique([list, numel(D) + [hangs{:}]], 'stable');
        drop(list);
        for i = 1:numel(first)
            if first(i) > numel(D)
                if ~any(B(:, end) == first(i))   % not yet there with its dimension
                    placeMark(first(i) - numel(D));
                end
                continue
            end
            placeDim(first(i));
            for j = freedom(hangs{i})
                if ~any(B(:, end) == numel(D) + j)
                    placeMark(j);
                end
            end
        end
    end

    function list = inWay(owner)
        % the dimensions and marks that a sign or a line of the owner runs into
        [b, g] = deal(B(B(:, end) == owner, 1:4), G(G(:, end) == owner, 1:4));
        [b1, g1] = deal(B(B(:, end) ~= owner, :), G(G(:, end) ~= owner, :));
        list = [b1(any(boxHit(b1(:, 1:4), b), 2) | any(segHit(g, b1(:, 1:4)), 1).', end)
            g1(any(segHit(g1(:, 1:4), b), 2), end)];
        cuts1 = G(G(:, end) == owner & G(:, 5) == LEAD, 1:4);
        if nnz(segCross(shorter(cuts1), rims, 0.01)) > 0       % driven through a cut face by the other
            list = [list; numel(D) + find([M.dim] > 0 & strcmp({M.kind}, 'frame')).'];       % frames of axes
            list = list(list ~= owner);
        end
        list = reshape(unique(list(list > 0)), 1, []);
    end

    function k = freedom(k)
        % the marks with the least choice first: datums, frames on an axis, on a face, on a
        % cylinder, a mere text
        choice = arrayfun(@(i) strcmp(M(i).kind, 'frame') * (1 + (M(i).dim == 0 || M(i).onExt) + isempty(M(i).stubs) ...
            + ~isempty(M(i).text)), k);
        [~, order] = sort(choice);
        k = k(order);
    end

    function placeMark(k)
        if strcmp(M(k).kind, 'datum')
            placeDatum(k);
        elseif M(k).dim > 0 && strcmp(D(M(k).dim).kind, 'hole')
            placeUnder(k);
        elseif M(k).dim > 0 && ~M(k).onExt
            placeOnAxis(k);
        else
            placeFrames(k);
        end
    end

    function put(owner, text, thick, lines)
        % boxes of texts, thin boxes of dimension lines and lines with their kind
        me = owner;
        B = [B; owned(text)];
        Q = [Q; owned(thick)];
        G = [G; owned(lines)];
        grow([text; lines(:, 1:4)]);
    end

    function q = owned(q)
        q = [q, repmat(me, size(q, 1), 1)];
    end

    function drop(owners)
        B = B(~ismember(B(:, end), owners), :);
        Q = Q(~ismember(Q(:, end), owners), :);
        G = G(~ismember(G(:, end), owners), :);
        taken = taken(~ismember(taken(:, end), owners), :);
        box = [min([first0(1:2); taken(:, 1:2)], [], 1), max([first0(3:4); taken(:, 3:4)], [], 1)];
    end

    function c = trouble(owner)
        % what the overlaps and crossings of an owner with the others cost
        [b, q, g] = deal(B(B(:, end) == owner, 1:4), Q(Q(:, end) == owner, 1:4), G(G(:, end) == owner, :));
        [b1, q1, g1] = deal(B(B(:, end) ~= owner, 1:4), Q(Q(:, end) ~= owner, 1:4), G(G(:, end) ~= owner, :));
        c = PRICE.on * (nnz(boxHit(b, [b1; q1])) + nnz(segHit(g1(:, 1:4), b)) + nnz(segHit(g(:, 1:4), b1))) ...
            + PRICE.line * nnz(boxHit(q, q1));
        of = @(x, kind) x(x(:, 5) == kind, 1:4);
        c = c + PRICE.line * (nnz(segCross(of(g, DIM), of(g1, DIM))) + nnz(segCross(of(g, LEAD), of(g1, LEAD)))) ...
            + PRICE.dimExt * (nnz(segCross(of(g, DIM), of(g1, EXT))) + nnz(segCross(of(g, EXT), of(g1, DIM)))) ...
            + PRICE.leadDim * (nnz(segCross(of(g, LEAD), of(g1, DIM))) + nnz(segCross(of(g, DIM), of(g1, LEAD)))) ...
            + PRICE.cutFace * nnz(segCross(shorter(of(g, LEAD)), rims, 0.01));
        c = c + PRICE.on * (alongAnother(g(g(:, 5) == LEAD, :), g1(g1(:, 5) == DIM, :)) ...
            + alongAnother(g1(g1(:, 5) == LEAD, :), g(g(:, 5) == DIM, :)));
    end

    function n = alongAnother(lead, dims)
        % how many leaders run on the line of a dimension that is not their own, where the two
        % would read as one line; rows of G
        n = 0;
        if isempty(lead) || isempty(dims)
            return
        end
        of = lead(:, 6);
        mark = of > numel(D);
        of(mark) = [M(of(mark) - numel(D)).dim];
        for side = 1:2                     % upright lines, level ones
            u = abs(lead(:, side) - lead(:, side + 2)) < 1e-9;
            w = abs(dims(:, side) - dims(:, side + 2)) < 1e-9;
            [p, q] = deal(sort(lead(u, [3 5] - side), 2), sort(dims(w, [3 5] - side), 2));
            both = min(p(:, 2), q(:, 2).') - max(p(:, 1), q(:, 1).');
            n = n + nnz(abs(lead(u, side) - dims(w, side).') < 1 & both > 1 & of(u, 1) ~= dims(w, 6).');
        end
    end

    function yes = onFace(b)
        % true for a box that stands on a cut face
        [x, y] = meshgrid(linspace(b(1) + 0.2, b(3) - 0.2, 7), linspace(b(2) + 0.2, b(4) - 0.2, 7));
        yes = any(cellfun(@(q) any(inpolygon(x(:), y(:), q(:, 1) * s, q(:, 2) * s)), view.hatch));
    end

    function yes = roomForDatum(tips)
        % true where the letter on one end of a dimension line can stand beside the part, clear of
        % the extension lines still to come on that side
        toCome = {ahead('below'), ahead('above')};
        for longer = 0:3:30
            far = [1.5 3.5] * h + longer;
            b = [tips(1, 1) - h, tips(1, 2) - far(2), tips(1, 1) + h, tips(1, 2) - far(1)
                tips(2, 1) - h, tips(2, 2) + far(1), tips(2, 1) + h, tips(2, 2) + far(2)];
            met = cellfun(@(x) any(x > b(1, 1) - 0.5 & x < b(1, 3) + 0.5), toCome).';
            if any(~any(boxHit(b, mask), 2) & ~met)
                yes = true;
                return
            end
        end
        yes = false;
    end

% ---------------------------------------------------------------- dimensions

    function placeDim(k)
        d = D(k);
        best = struct('cost', Inf);
        toCome = struct();                 % the extension lines still to come, by side
        leads = G(G(:, 5) == LEAD, :);
        lettered = any([M.dim] == k & strcmp({M.kind}, 'datum'));
        for j = 1:numel(d.place)
            base = 12 * (j - 1);
            switch d.place{j}
                case 'on'
                    if any(strcmp(d.kind, {'radius', 'hole'}))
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
        if isfield(best, 'row')            % the hole the line leads to
            D(k).a = d.a([best.row, 1:best.row - 1, best.row + 1:end], :);
            D(k).b = d.b([best.row, 1:best.row - 1, best.row + 1:end], :);
        end
        acrossAt(k) = NaN;
        if strcmp(best.where, 'on') && strcmp(d.kind, 'diameter')
            acrossAt(k) = best.line(1);
        end
        stroke = [best.line(1:end - 1, :), best.line(2:end, :)];
        put(k, best.text, thin(stroke), [stroke, repmat(DIM, size(stroke, 1), 1); best.ext, repmat(EXT, size(best.ext, 1), 1)]);
        for j = under(k)
            placeUnder(j);
        end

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
                    if lettered && c.cost < best.cost && ~roomForDatum(c.tips)
                        c.cost = c.cost + PRICE.on;
                    end
                elseif isfield(c, 'row')
                    c.cost = c.cost + growth(c.text);
                elseif ~strcmp(c.where, 'on')
                    if ~isfield(toCome, c.where)
                        toCome.(c.where) = ahead(c.where);
                    end
                    c.cost = c.cost + PRICE.line * inRowOfAnother(k, c.line) + 8 * nnz(toCome.(c.where) > c.span(1) & toCome.(c.where) < c.span(2)) ...
                        + 6 * nnz(segHit(c.ext, faces));     % rather from the side it lies on
                end
                if any(strcmp(c.where, {'above', 'below'}))      % rather beside the diameters, whose
                    over = acrossAt > min(c.line(:, 1)) - 1 & acrossAt < max(c.line(:, 1)) + 1;
                    c.cost = c.cost + 3 * nnz(over);
                    hit = B(any(segHit(c.ext, B), 1), end);   % texts have to rise over this row
                    c.cost = c.cost + 40 * nnz(over(hit(hit > 0 & hit <= numel(D))));
                end
                if ~any(strcmp(c.where, {'on', 'bore'}))
                    c.cost = c.cost + PRICE.line * nnz(boxHit(thin(q), Q)) ...
                        + PRICE.on * nnz(boxHit(thin(q), mask)) * ~strcmp(c.where, 'in') ...
                        + PRICE.on * alongAnother(leads, [q, repmat([DIM, k], size(q, 1), 1)]);
                end
                if c.cost < best.cost
                    best = c;
                end
            end
        end
    end

    function n = inRowOfAnother(k, line)
        % how many dimensions stand in the row of that line of the dimension k, where one of the two
        % carries a datum or frames and tight asks for rows of their own
        n = 0;
        if numel(tight) < 3 || tight(3) == 0
            return
        end
        side = 1 + strcmp(D(k).dir, 'h');  % x is the same along a vertical line, y along another
        same = G(G(:, 5) == DIM & all(abs(G(:, [side, side + 2]) - line(1, side)) < 1, 2), 6);
        same = unique(same(same > 0 & same <= numel(D) & same ~= k));
        carries = ismember([k; same], [M(~strcmp({M.kind}, 'balloon')).dim]);
        n = nnz(carries(1) | carries(2:end));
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
            edge = struct('above', outer(4), 'below', outer(2), 'left', -outer(1), 'right', -outer(3));
            side = 1 - 2 * any(strcmp(where, {'below', 'right'}));
            at = edge.(where) + side * (mm.dim_first + (row - 1) * mm.dim_next);
        end
        L = m(2) - m(1);
        w = gbd.cad.drw.textWidth(d.text, h) + 0.7 * h * d.basic;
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
                'offset', at - n(1), 'text', [t - PAD, at + 0.15, t + w + PAD, at + AIR + (1.1 + 0.25 * d.basic) * h], ...
                'span', [t, t + w]);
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
        shared = any(arrayfun(@(m) strcmp(m.kind, 'frame') && ~(m.dim > 0) && any(strcmp(m.surfaceId, d.surfaceId)), M));
        for j = 1:numel(d.at)
            x = d.at(j) * s;
            if shared && numel(d.at) > 1   % on a short seat off the middle: the leader of the frame
                beside = max(x - min(d.at) * s, max(d.at) * s - x);       % ends on it too, 4 mm away
                aside = 10 * (beside < 4.2);
            else
                aside = 0;
            end
            for up = [1 -1]
                for lift = 0:3:45
                    y = up * (r + 1.5 + 2 * mm.arrow_length * ~inside + lift);
                    t = sort([y, y + up * w]);
                    c = struct('cost', base + 0.12 * lift + 0.6 * (j - 1) + 4 * (up < 0) + aside, 'where', 'on', ...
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
        % a radius or a hole: the arrow on the arc, the text on a shelf outside
        w = gbd.cad.drw.textWidth(d.text, h);
        turns = [40 -40 55 -55 25 -25 70 -70];         % clear of the centre lines
        rows = 1;
        reach = 8:4:28;
        if strcmp(d.kind, 'hole')
            reach = [reach, 36 46 56 68 80 94 110];    % over a wide face to the outside of the part
            turns = [20 -20 40 -40 60 -60];
            rows = unique(round(linspace(1, size(d.a, 1), 12)));
        end
        [W, H] = deal(0, -0.15);           % of the frames under the text (placeUnder) and the room below them
        for j = under(find(strcmp({D.id}, d.id)))
            [~, ~, W, H] = blockOf(M(j));
            H = H + 1.5 * PAD;
        end
        list = [];
        for row = rows
            c0 = d.a(row, :) * s;
            arm = d.b(row, :) * s - c0;
            for turn = turns
                q = atan2d(arm(2), arm(1)) + turn;
                for far = reach
                    e = [cosd(q), sind(q)];
                    tip = c0 + hypot(arm(1), arm(2)) * e;
                    elbow = tip + far * e;
                    way = 1 - 2 * (e(1) < 0);
                    t = elbow(1) + way * [1, 1 + w];
                    x = sort([t, t(1) + way * W]);
                    list = [list, struct('cost', 0.02 * abs(abs(turn) - 40) + 0.1 * far + 0.1 * row, 'where', 'on', ...
                        'line', [t(2), elbow(2); elbow; tip], 'tips', tip, 'inside', false, 'ext', zeros(0, 4), ...
                        'textAt', [mean(t), elbow(2) + AIR + h / 2], 'turned', false, 'offset', far, ...
                        'text', [x(1) - PAD, elbow(2) - H, x(end) + PAD, elbow(2) + AIR + 1.1 * h], 'span', sort(t), ...
                        'row', row)]; %#ok<AGROW>
                end
            end
        end
    end

% ---------------------------------------------------------------- balloons

    function placeBalloons(list)
        % each balloon goes to the point of its part that is nearest to its place; the places
        % follow from the points, so both are found in turns
        keep = zeros(1, 0);                % the extension lines of the dimensions along the view
        for d = D(strcmp({D.dir}, 'h'))
            keep = [keep, [d.a(1), d.b(1)] * s]; %#ok<AGROW>
        end
        for b = B.'                        % and the letters of the cut lines
            keep = [keep, b(1):2:b(3), b(3)]; %#ok<AGROW>
        end
        points = {M(list).targets};
        spot = cell2mat(cellfun(@(t) t(1, 1:2) * s, points(:), 'UniformOutput', false));
        least = Inf;
        for turn = 1:8                     % four settle it; more only while a line runs through a balloon
            [now, left] = gbd.cad.drw.balloons(spot, X, mm.balloon_d, 4, keep);
            if turn >= 4 && left < least
                [c, at, least] = deal(now, spot, left);
            end
            if least == 0
                break
            end
            for i = 1:numel(list)
                t = points{i} * s;
                [~, near] = min(hypot(t(:, 1) - now(i, 1), t(:, 2) - now(i, 2)));
                spot(i, :) = t(near, :);
            end
        end
        spot = at;
        for i = 1:numel(list)
            k1 = list(i);
            r = mm.balloon_d / 2;
            [M(k1).prims, M(k1).items, M(k1).at, M(k1).box, M(k1).ext] = deal(gbd.cad.drw.balloon(M(k1).letter, c(i, :), ...
                spot(i, :), h, mm.balloon_d), [c(i, :); spot(i, :)], c(i, :), c(i, [1 2 1 2]) + r * [-1 -1 1 1], zeros(0, 4));
            put(numel(D) + k1, M(k1).box, zeros(0, 4), [c(i, :), spot(i, :), LEAD]);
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
            room = roomOf(m);
            for longer = 0:3:15            % a longer line reaches over an extension line or a hub
                for t = m.targets.'
                    spots(end + 1, :) = [t(1:2).' * s, atan2d(t(4), t(3)), 0.02 * size(spots, 1) + cornerPrice(t(5) * s, room) ...
                        + 0.4 * longer + (longer > 0), NaN, longer]; %#ok<AGROW>
                end
            end
            for t = m.stubs.'
                for far = 6:4:50
                    spots(end + 1, :) = [t(1) * s, t(2) * s + t(3) * far, 90 - 90 * t(4), 3 + 0.2 * far, t(2) * s, 0]; %#ok<AGROW>
                end
            end
        end
        best = Inf;
        beyond = 0;                        % room for what stands beside the letter
        if ~isempty(m.of)
            beyond = gbd.cad.drw.textWidth(m.of, h) + 0.6 * h;
        end
        for q = spots.'
            % the box of gbd.cad.drw.datumSymbol: 3.5 h from the surface, 2h across
            way = round([cosd(q(3)), sind(q(3))]);
            far = 3.5 * h + q(6);
            b = [q(1:2).' + min(far * way, 0) - h * (way == 0), q(1:2).' + max(far * way, 0) + h * (way == 0)];
            if q(6) > 0                    % of a longer one the square alone keeps others away
                b = [q(1:2).' + min(far * way, (far - 2 * h) * way) - h * (way == 0), ...
                    q(1:2).' + max(far * way, (far - 2 * h) * way) + h * (way == 0)];
            end
            b([1 3]) = b([1 3]) + beyond * [-(way(1) < 0), way(1) >= 0];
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
            if cost < best                 % the letter itself, beside its triangle
                [near, off] = deal(q(1:2).' + (far - 2 * h) * way, q(1:2).' + far * way);
                cost = cost + PRICE.on * onFace([min(near, off) - h * (way == 0), max(near, off) + h * (way == 0)]);
            end
            if cost < best
                best = cost;
                [M(k).at, M(k).box, M(k).ext, M(k).way, M(k).stem] = deal(q(1:2).', b, e, q(3), 0.8 * h + q(6));
            end
        end
        M(k).prims = gbd.cad.drw.datumSymbol(m.letter, M(k).at(1), M(k).at(2), h, M(k).way, M(k).stem);
        way = round([cosd(M(k).way), sind(M(k).way)]);
        if ~isempty(m.of)
            c = M(k).at + (1.7 * h + M(k).stem) * way;
            left = way(1) < 0;
            anchor = {'lm', 'rm'};
            M(k).prims = [M(k).prims, gbd.cad.drw.prim('text', [c(1) + (1 - 2 * left) * 1.3 * h, c(2)], m.of, h, ...
                anchor{1 + left}, 'lw', h / 10)];
        end
        g = [M(k).ext, repmat(EXT, size(M(k).ext, 1), 1)];
        if M(k).stem > h
            g(end + 1, :) = [M(k).at, M(k).at + (0.7 * h + M(k).stem) * way, LEAD];
        end
        put(numel(D) + k, M(k).box, zeros(0, 4), g);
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
            rows = inTwo(m.text, h);
            first = max(cellfun(@(t) gbd.cad.drw.textWidth(t, h), rows)) + 1;
            p = gbd.cad.drw.prim('line', [0 0; first 0], 'layer', 'leader', 'lw', mm.line_thin);
            for i = 1:numel(rows)          % the last line stands on the shelf
                p = [p, gbd.cad.drw.prim('text', [0.5, AIR + (numel(rows) - i) * 1.6 * h], rows{i}, h, 'lb', ...
                    'lw', mm.line_thin)]; %#ok<AGROW>
            end
            [W, H] = deal(first, AIR + (1.6 * numel(rows) - 0.3) * h);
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
        beside = G(G(:, 5) == DIM & abs(G(:, 1) - G(:, 3)) < 1e-9 & abs(G(:, 1) - x) < 1.5, [2 4]);
        for up = [1 -1]
            y0 = max(up * d.line(:, 2));
            tip = [x, up * max(up * d.tips(:, 2))];
            for far = 3:2:max(60 + 60 * inner, max(X(4), -X(2)) - y0 + 30)     % at least out of the part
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
                    cost = cost + priceOf(fat, ~inner, zeros(0, 4), zeros(0, 4));
                    if inner
                        cost = cost + inPart(fat);
                    end
                    if cost < best
                        cost = cost + sum(leaderPrice([q(1, :); x, y + h, x, up * y0], inner, 0));
                        stem = sort([up * (y0 + 0.5), y + h]);     % on the line of another dimension
                        cost = cost + PRICE.on * nnz(min(beside, [], 2) < stem(2) & max(beside, [], 2) > stem(1));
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

    function k = under(dim)
        % the marks that hang under the callout of a pattern of holes
        k = zeros(1, 0);
        if strcmp(D(dim).kind, 'hole')
            k = find([M.dim] == dim & strcmp({M.kind}, 'frame'));
        end
    end

    function placeUnder(k)
        % the frames of a pattern of holes hang under its callout, whose box holds them
        [p, items, W, H] = blockOf(M(k));
        shelf = D(M(k).dim).line(1:2, :);  % from the end of the text to the elbow
        x = shelf(2, 1) + 1;
        if shelf(1, 1) < shelf(2, 1)
            x = shelf(2, 1) - 1 - W;
        end
        at = [x, shelf(2, 2) - PAD - H];
        keep(k, p, items, at, [at, at + [W, H]], zeros(0, 2));
    end

    function placeFrames(k)
        % a bore may have its frames outside, at an extension line of its diameter, or inside
        % the hollow part, at the bore itself; the cheaper one is taken
        m = M(k);
        [p, items, W, H, first] = blockOf(m);
        best = Inf;
        inner = m.dim > 0 && strcmp(D(m.dim).place{1}, 'bore');
        tryFrames(inner, false);
        if m.onExt && ~inner
            tryFrames(true, true);
        end
        if isinf(best)                     % no place at all: beside everything, and it will show
            T = targetsOf(m, inner);
            q = [box(3) + 3, box(4) - H];
            keep(k, p, items, q, [q, q + [W H]], [q + [0 h]; T(1, 1:2)]);
            M(k).inner = inner;
        end
        commit(k);

        function tryFrames(inner, within)      % within: only places inside the view
            [T, stubs] = targetsOf(m, inner);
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
            free = ~any(boxHit(fat, [B(:, 1:4); Q(:, 1:4); part]), 2) ...
                & (~within | all(P(:, 1:2) > X(1:2), 2) & all(P(:, 3:4) < X(3:4), 2));
            [P, fat] = deal(P(free, :), fat(free, :));
            free = ~any(segHit(lines, fat), 1).';
            P = P(free, :);
            away = @(b) tight(1) * (max(0, box(1) - b(:, 1)) + max(0, b(:, 3) - box(3))) ...
                + tight(2) * (max(0, box(2) - b(:, 2)) + max(0, b(:, 4) - box(4)));
            base = 0.35 * away(P);
            if inner && ~isempty(chains)       % a text that stands on a chain line interrupts it
                base = base + PRICE.chain * any(segHit(chains, P), 1).';
            end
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
                    [~, first1] = mink(cost(near), 400);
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
                        M(k).inner = inner;
                    end
                end
            end
        end
    end

    function [T, stubs] = targetsOf(m, inner)
        % rows [x y nx ny price stub] of the points a leader may go to; stubs the lines
        % [x1 y1 x2 y2 number] that extend the surface to them
        T = zeros(0, 6);
        stubs = zeros(0, 5);
        if m.onExt && m.dim > 0 && ~inner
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
        room = roomOf(m);
        for t = m.targets.'
            T(end + 1, :) = [t(1:2).' * s, t(3:4).', 0.05 * size(T, 1) + cornerPrice(t(5) * s, room), 0]; %#ok<AGROW>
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
        M(k).inner = false;
        [M(k).prims, M(k).items, M(k).at, M(k).box, M(k).leader, M(k).ext] = ...
            deal(moved(p, at), items + at, at, b, leader, zeros(0, 4));
    end

    function commit(k)
        q = [M(k).leader(1:end - 1, :), M(k).leader(2:end, :)];
        put(numel(D) + k, M(k).box + [-1 -1 1 1] * PAD / 2, zeros(0, 4), ...
            [q, repmat(LEAD, size(q, 1), 1); M(k).ext, repmat(EXT, size(M(k).ext, 1), 1)]);
    end

% ---------------------------------------------------------------- the cut and the name

    function list = cutLines(cuts)
        list = struct('letter', {}, 'line', {}, 'arrows', {}, 'letters', {});
        faces1 = edges(abs(edges(:, 1) - edges(:, 3)) < 1e-6, 1);
        for c = cuts
            x = c.h * s;
            for arrow = [10 9 8 7 11 12 13 14 10]      % no letter in line with a face, whose signs
                if all(abs(faces1 - x + c.way * (arrow + 3.5)) > 3.3)      % are led out there
                    break
                end
            end
            y = [X(2) - 9, X(4) + 9];
            ends = [y(1) + 3, y(2) - 3];
            tail = x - c.way * arrow;
            q = struct('letter', c.letter, 'line', [x y(1); x y(2)], ...
                'arrows', [tail, ends(1), x, ends(1); tail, ends(2), x, ends(2)], ...
                'letters', [tail - c.way * 3.5, ends(1); tail - c.way * 3.5, ends(2)]);
            list(end + 1) = q; %#ok<AGROW>
            xx = sort([x, q.letters(1, 1) - c.way * 2.5]);
            % in CATIA the arrow is 20 mm long at 1:1 and its letter stands on it (seen in release 19)
            cc = sort([x, x - c.way * min(40, 20 * s)]);
            put(0, [xx([1 1]).', ends.' - 3.2, xx([2 2]).', ends.' + 3.2; ...
                cc([1 1]).', ends.' - 1.5, cc([2 2]).', ends.' + 8], zeros(0, 4), ...
                [x, y(1), x, X(2), DIM; x, X(4), x, y(2), DIM]);
        end
    end

    function placeZooms()
        % a thin circle round what a detail shows, its letter beside it, inside a hollow part too
        view.zooms = gbd.cad.drw.prim();
        for z = zooms
            b = z.box * s;
            c = (b(1:2) + b(3:4)) / 2;
            r = norm(b(3:4) - b(1:2)) / 2;
            H = mm.text_dim;
            best = Inf;
            for a = 0:30:330
                at = c + (r + 0.8 * H) * [cosd(a), sind(a)];
                t = [at - 0.6 * H, at + 0.6 * H];
                cost = priceOf(t, false, zeros(0, 4), zeros(0, 4)) + inPart(t) + 0.001 * a;
                if cost < best
                    best = cost;
                    spot = at;
                end
            end
            view.zooms = [view.zooms, gbd.cad.drw.prim('circle', c, r, 'layer', 'view', 'lw', mm.line_thin), ...
                gbd.cad.drw.prim('text', spot, z.letter, H, 'cm', 'layer', 'view', 'lw', mm.line_thin)];
            put(-1, [spot - 0.6 * H, spot + 0.6 * H], zeros(0, 4), zeros(0, 5));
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
        if ~isempty(view.box2)             % a detail has a scale of its own
            text = sprintf('%s (%s)', text, scaleText(s));
        end
        H = mm.text_title;
        w = gbd.cad.drw.textWidth(text, H);
        [x, y] = deal(mean(X([1 3])), box(4) + 4);     % above the view and all its signs
        view.label = gbd.cad.drw.prim('text', [x, y], text, H, 'cb', 'layer', 'note', 'lw', mm.line_thin);
        view.labelBox = [x - w / 2 - 1, y - 1.5, x + w / 2 + 1, y + 1.3 * H];
        put(-1, view.labelBox, zeros(0, 4), zeros(0, 5));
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

    function c = cornerPrice(r, room)
        % a tip nearer than 2 mm to the end of the edge could be read as that of the next surface;
        % nearer than 1 mm it is, so that is taken only where the edge has no better place
        c = PRICE.corner * max(0, 2 - r) + PRICE.near * (r < min(1, 0.66 * room) - 1e-9);
    end

    function r = roomOf(m)
        % the distance from the ends of its edge that a tip can have at best [mm on the sheet]
        r = 0;
        if ~isempty(m.targets)
            r = max(m.targets(:, 5)) * s;
        end
    end

    function c = inPart(b)
        % what a sign inside a hollow part costs: cut faces and edges are in its way
        c = PRICE.on * (nnz(boxHit(b, faces)) + nnz(segHit(edges, b)));
    end

    function c = leaderPrice(q, inner, air)
        % what the lines q, one a row, cost on their way: through a cut face dear, over the rest
        % of the part a little; inner true for one that has to start inside the part, air the
        % distance [mm] it keeps from the part
        c = PRICE.cutFace * sum(segCross(shorter(q), rims, 0.01), 2);
        level = abs(q(:, 2) - q(:, 4)) < 1e-9;      % one level with the edge of a face reads as that edge
        if any(level)
            c(level) = max([c(level), PRICE.cutFace * sum(segCross(shorter(q(level, :)) + [0 0.3 0 0.3], rims, 0.01), 2), ...
                PRICE.cutFace * sum(segCross(shorter(q(level, :)) - [0 0.3 0 0.3], rims, 0.01), 2)], [], 2);
        end
        if ~inner
            overIt = sum(lengthInside(q, mask), 2);
            c = c + PRICE.overPart * any(segHit(shorter(q), mask + [-1 -1 1 1] * air), 2) + 2 * overIt ...
                + PRICE.leadDim * (lengthOver(q, mask) > 10.5);   % it seems to belong to what it crosses
        end
        c = c + PRICE.on * sum(segHit(q, B), 2);
        e = G(G(:, 5) == EXT, 1:4);        % beside an extension line it would read as one line with it
        if ~isempty(e)
            e = [min(e(:, 1), e(:, 3)), min(e(:, 2), e(:, 4)), max(e(:, 1), e(:, 3)), max(e(:, 2), e(:, 4))] + 0.8 * [-1 -1 1 1];
            c = c + 4 * sum(max(0, lengthInside(q, e) - 3), 2);
        end
        if ~isempty(G)
            c = c + PRICE.leadDim * sum(segCross(q, G(G(:, 5) == DIM, 1:4)), 2) ...
                + PRICE.leadExt * sum(segCross(q, G(G(:, 5) == EXT, 1:4)), 2) ...
                + PRICE.line * sum(segCross(q, G(G(:, 5) == LEAD, 1:4)), 2);
        end
    end

    function c = growth(b)
        c = 0.35 * (tight(1) * (max(0, box(1) - b(1)) + max(0, b(3) - box(3))) ...
            + tight(2) * (max(0, box(2) - b(2)) + max(0, b(4) - box(4))));
    end

    function grow(q)
        if ~isempty(q)
            x = q(:, [1 3]);
            y = q(:, [2 4]);
            all1 = [min(x(:)), min(y(:)), max(x(:)), max(y(:))];
            taken(end + 1, :) = [all1, me];
            box = [min(box(1:2), all1(1:2)), max(box(3:4), all1(3:4))];
        end
    end
end

function L = interrupted(L, B)
% An upright line [x y1; x y2] in pieces, two rows each, without what lies in the boxes B.
x = L(1);
y = L(:, 2).';
for b = sortrows(B(B(:, 1) < x & B(:, 3) > x & B(:, 2) > y(1) & B(:, 4) < y(end), :), 2).'
    if b(2) > y(end - 1)
        y = [y(1:end - 1), b(2), b(4), y(end)];
    elseif b(4) > y(end - 1)
        y(end - 1) = b(4);
    end
end
L = [repmat(x, numel(y), 1), y.'];
end

function rows = inTwo(text, h)
% A long text in two lines of about the same width, parted behind a comma or before a bracket.
rows = {text};
if gbd.cad.drw.textWidth(text, h) > 45     % mm
    at = regexp(text, '(?<=,) | (?=\()');
    if isempty(at)
        return
    end
    width = arrayfun(@(k) max(gbd.cad.drw.textWidth(text(1:k - 1), h), gbd.cad.drw.textWidth(text(k + 1:end), h)), at);
    [~, k] = min(width);
    rows = {text(1:at(k) - 1), text(at(k) + 1:end)};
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
