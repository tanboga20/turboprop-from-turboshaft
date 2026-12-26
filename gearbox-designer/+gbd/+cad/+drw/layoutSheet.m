function sheet = layoutSheet(sheet, part, V, D, M, R)
%LAYOUTSHEET The size, the scale and the places of everything on the sheet of a part.
%   sheet = gbd.cad.drw.layoutSheet(sheet, part, V, D, M, R): V, D, M the views, dimensions
%   and marks (gbd.cad.drw.viewsOf, dimsOf, annotate), R the drawing rules. sheet comes with
%   lang, notes (cellstr) and gearTable, and leaves with
%     size 'A3', 'A2', 'A1' or 'A0', paper [w h] and catiaPaper (its number in CATIA: 5, 4, 3, 2)
%     scale, scaleText ('1:2')
%     area       the frame of the sheet [x0 y0 x1 y1], titleRect, tableRect ([] without a table):
%                the gear data, or the parts list of the assembly, which stands on the title block
%     noteRect, noteLines (the notes broken to its width)
%     views, dims, marks    in mm on the sheet; the balloons of the assembly are marks too
%     fill       the share of the views, with their dimensions and marks, in the area that
%                title block, table and notes leave
%     tried      size, scale, fill and clear (the first condition below) of each sheet tried
%     findings   sheet_overflow when the part does not fit on A0 at the smallest scale
%
%   The sheets are tried from the smallest, each with the largest scale of the series
%   (R.scales) at which every view has a place; where the signs need too much room, a narrower and
%   a lower arrangement of them are tried too, last one in which each dimension with a datum or
%   frames has a row of its own. The first is taken on which
%     - the thinnest wall and the shortest length are 2.5 mm wide on the paper (assumption of
%       the app: five thick lines, so that both edges and the hatch between them can be seen),
%     - and the part is drawn in full size or larger, or the views have a fill of
%       R.mm.main_view_fill.
%   The search ends there. A sheet replaces a smaller one only when its fill is larger by a
%   quarter; one that does not meet the first condition is taken only when none does. A0 is
%   tried only when the thinnest wall would be less than half as wide as that on every smaller
%   sheet, as in the halves of a large housing with three views, or when the signs find no free
%   place on any of them. A scale at which a sign finds
%   no place beside the part, or only one whose leader runs through it, does not meet the first
%   condition either, nor does one at which two signs lie on one another or a line runs through
%   one (overlaps). All views count for the fill: the section of a disc alone is a narrow strip that fills no sheet.
%   The main view and the views from the ends stand side by side on one axis, view_gap apart,
%   where the margins are widest. An optional view (gbd.cad.drw.viewsOf) comes last: it is drawn where the sheet taken has room.

PAPER = {'A3', [420 297], 5; 'A2', [594 420], 4; 'A1', [841 594], 3; 'A0', [1189 841], 2};
mm = R.mm;
CLEAR = 2.5;                               % mm on the paper
GAIN = 1.25;                               % the fill a larger sheet has to gain
TIGHT = [1 1 0; 6 1 0; 1 6 0; 1 1 1];      % how dear width and height are, own rows (arrangeView)
SPARE = 60;                                % mm that a narrower arrangement can save at most
kept = cell(numel(R.scales), size(TIGHT, 1));
best = [];
extra = V([V.optional]);
V = V(~[V.optional]);
thin = thinnest(part, D);
tried = struct('size', {}, 'scale', {}, 'fill', {}, 'clear', {});
for readable = [true false]                % scales at which a wall is too thin only when no other fits
    list = find((thin * R.scales >= CLEAR - 1e-9) == readable);
    for i = 1:size(PAPER, 1) - 1
        q = tryPaper(i, list);
        if isempty(q)
            continue
        end
        filled = q.clear && q.fill >= mm.main_view_fill;
        good = filled || q.clear && q.scale >= 1;
        tried(end + 1) = struct('size', PAPER{i, 1}, 'scale', q.scale, 'fill', q.fill, 'clear', q.clear); %#ok<AGROW>
        if isempty(best) || q.clear && (~best.clear || q.fill > GAIN * best.fill) ...
                || ~q.clear && ~best.clear && q.scale > best.scale
            best = q;
        end
        if good
            break
        end
    end
    if ~isempty(best)
        break
    end
end
if isempty(best) || thin * best.scale < CLEAR / 2 || ~best.free     % free: nothing stands on anything
    i = size(PAPER, 1);
    q = tryPaper(i, 1:numel(R.scales));
    if ~isempty(q)
        tried(end + 1) = struct('size', PAPER{i, 1}, 'scale', q.scale, 'fill', q.fill, 'clear', q.clear);
        if isempty(best) || q.free && ~best.free || q.scale > best.scale && (q.free || ~best.free)
            best = q;
        end
    end
end
if isempty(best)                           % it fits nowhere: A0, the smallest scale, and a finding
    i = size(PAPER, 1);
    F = fixedParts(sheet, PAPER{i, 2}, mm);
    A = arranged(V, D, M, R.scales(end), R, sheet.lang, [1 1]);
    best = struct('A', A, 'F', F(1), 'origin', forced(A, F(1).area, mm), 'fill', NaN, 'scale', R.scales(end), 'paper', i);
    name = {part.name_tr, part.name_en};
    msg = gbd.calc.shared.say('drwsheet_overflow', name, scaleText(R.scales(end)));
    sheet.findings(end + 1) = struct('code', 'sheet_overflow', 'msg_tr', msg{1}, 'msg_en', msg{2});
end

for v = extra
    A = arranged(v, D([]), M([]), best.scale, R, sheet.lang, [1 1]);
    A = struct('V', [best.A.V, A.V], 'D', best.A.D, 'M', best.A.M);
    q = placed(A, fixedParts(sheet, PAPER{best.paper, 2}, mm), mm);
    if ~isempty(q)
        [best.A, best.F, best.origin, best.fill] = deal(q.A, q.F, q.origin, q.fill);
    end
end

[sheet.size, sheet.paper, sheet.catiaPaper] = PAPER{best.paper, :};
sheet.scale = best.scale;
sheet.scaleText = scaleText(best.scale);
for f = {'area', 'titleRect', 'tableRect', 'noteRect', 'noteLines'}
    sheet.(f{1}) = best.F.(f{1});
end
sheet.fill = best.fill;
sheet.tried = tried;
V = best.A.V;
D = best.A.D;
M = best.A.M;
for k = 1:numel(V)
    V(k) = shifted(V(k), best.origin(k, :));
end
for k = 1:numel(D)
    o = best.origin(strcmp({V.name}, D(k).view), :);
    for f = {'line', 'tips', 'textAt'}
        D(k).(f{1}) = D(k).(f{1}) + o;
    end
    D(k).ext = D(k).ext + [o o];
end
for k = 1:numel(M)
    o = best.origin(strcmp({V.name}, M(k).view), :);
    M(k).prims = moved(M(k).prims, o);
    M(k).at = M(k).at + o;
    M(k).box = M(k).box + [o o];
    M(k).ext = M(k).ext + [o o];
    if ~isempty(M(k).leader)
        M(k).leader = M(k).leader + o;
    end
    if ~isempty(M(k).items)
        M(k).items = M(k).items + o;
    end
end
sheet.views = V;
sheet.dims = D;
sheet.marks = M;

    function q = tryPaper(i, list)
        % the largest scale of the list at which every view has a place on the paper i, [] for none
        q = [];
        spare = [];                        % one without room for the signs, taken when there is no other
        F = fixedParts(sheet, PAPER{i, 2}, mm);
        for k = list
            s = R.scales(k);
            span = [max(V(1).mask(:, 3)) - min(V(1).mask(:, 1)), max(V(1).mask(:, 4)) - min(V(1).mask(:, 2))] * s;
            if any(span + 2 * mm.dim_first > F(1).area(3:4) - F(1).area(1:2))
                continue
            end
            for j = 1:size(TIGHT, 1)       % the signs as they stand best, narrow, low, in own rows
                if isempty(kept{k, j})
                    kept{k, j} = arranged(V, D, M, s, R, sheet.lang, TIGHT(j, :));
                end
                q = placed(kept{k, j}, F, mm);
                if ~isempty(q)
                    free = ~crowded(q.A) && ~overlaps(q.A, mm);
                    [q.scale, q.paper, q.free, q.clear] = deal(s, i, free, free && thin * s >= CLEAR - 1e-9);
                    if free
                        return
                    end
                    if isempty(spare)
                        spare = q;
                    end
                    continue
                end
                b = vertcat(kept{k, j}.V(~strcmp({V.side}, 'free')).box);
                if sum(b(:, 3) - b(:, 1)) - (F(1).area(3) - F(1).area(1)) > SPARE
                    break                  % too wide to be made good by moving signs
                end
            end
            if ~isempty(spare)             % a smaller scale leaves the signs still less room
                q = spare;
                return
            end
        end
    end
end

function tf = crowded(A)
% Whether a datum or a frame lies on the part or has its leader run through it, other than those
% that stand inside a hollow part or belong to a diameter measured there.
tf = false;
for v = A.V
    for m = A.M(strcmp({A.M.view}, v.name) & ~strcmp({A.M.kind}, 'balloon'))
        within = isequal(m.inner, true) || m.dim > 0 && any(strcmp(A.D(m.dim).place{1}, {'bore', 'in'}));
        if within
            continue
        end
        body = v.mask * v.scale;
        tf = tf || ~isempty(m.box) && any(boxHit(m.box, body)) || runsThrough(m.leader, body);
    end
end
end

function tf = runsThrough(path, body)
% Whether a leader comes out of the part again, as one through the hole of a plate to the next
% plate, or is on it for more than 10 mm before its arrow. body are the boxes of the part.
[STEP, OUT, LAST] = deal(0.25, 1, 10);     % mm
on = false(0, 1);
for k = 1:size(path, 1) - 1
    v = path(k + 1, :) - path(k, :);
    n = ceil(norm(v) / STEP);
    q = path(k, :) + ((1:n).' - 0.5) / n * v;
    on = [on; any(q(:, 1) >= body(:, 1).' - 1e-6 & q(:, 1) <= body(:, 3).' + 1e-6 ...     % no gap between two boxes
        & q(:, 2) > body(:, 2).' & q(:, 2) < body(:, 4).', 2)]; %#ok<AGROW>
end
tf = any(on);
if ~tf                                     % nor has a datum a leader
    return
end
r = runsOf(on);
len = STEP * (r(:, 2) - r(:, 1) + 1);
atArrow = r(:, 2) > numel(on) - 3;
tf = any(len > OUT & ~atArrow) || any(len > LAST);
end

function t = thinnest(part, D)
% The shortest length and the thinnest wall of a part [mm], not below 2 mm: a smaller step is
% read off its dimension, not off the picture.
t = min([D(strcmp({D.kind}, 'linear') & ~startsWith({D.view}, 'detail')).nominal]);
p = part.params(ismember({part.params.name}, {'wall', 'web', 'rim', 'plate_t', 'flange_t'}));
t = max(2, min([t, p.value]));
end

% ---------------------------------------------------------------- the views at one scale

function A = arranged(V, D, M, s, R, lang, tight)
% Every view with its dimensions and marks round it, in mm from its origin.
A = struct('V', V, 'D', D, 'M', M);
for f = {'prims', 'at', 'leader', 'box', 'ext', 'items', 'way', 'stem', 'inner'}
    if isempty(M)
        A.M(1).(f{1}) = [];                 % a sheet without a mark has the fields too
    end
    [A.M.(f{1})] = deal([]);
end
if isempty(M)
    A.M(1) = [];
end
extra = {'cuts', 'label', 'labelBox', 'zooms'};
for f = extra
    [A.V.(f{1})] = deal([]);
end
for k = 1:numel(V)
    cuts = [];
    zooms = [];
    for c = V(strcmp({V.parent}, V(k).name))
        letter = c.label_tr(1);
        if ~isempty(c.box2)
            zooms = [zooms, struct('letter', letter, 'box', c.box2)]; %#ok<AGROW>
            continue
        end
        if isnan(c.at)                     % a cut along the axis, seen towards the main view
            way = 1 - 2 * strcmp(V(k).side, 'right');
            cuts = [cuts, struct('letter', letter, 'h', c.offset * way, 'way', way)]; %#ok<AGROW>
        else
            cuts = [cuts, struct('letter', letter, 'h', c.at, 'way', -1)]; %#ok<AGROW>
        end
    end
    mine = find(strcmp({D.view}, V(k).name));
    his = find(strcmp({M.view}, V(k).name));
    marks = A.M(his);
    for i = 1:numel(his)                   % the dimensions of the marks, counted in this view
        marks(i).dim = max([0, find(mine == marks(i).dim)]);
    end
    s1 = s;
    if ~isempty(V(k).box2)                 % a detail is drawn larger
        s1 = min([R.scales(R.scales >= 4 * s - 1e-9), max(R.scales)]);
    end
    [v, d, marks] = arrangeView(A.V(k), A.D(mine), marks, cuts, zooms, s1, R, lang, tight);
    A.V(k) = v;
    A.D(mine) = d;
    for i = 1:numel(his)
        marks(i).dim = M(his(i)).dim;
        A.M(his(i)) = marks(i);
    end
end
for k = 1:numel(V)
    p = find(strcmp({V.name}, V(k).parent), 1);
    if ~isempty(p) && isempty(V(k).box2)
        q = A.V(p).cuts(strcmp({A.V(p).cuts.letter}, V(k).label_tr(1)));
        A.V(k).cut = q.line([1 end], :) / s;     % whole, also where a text interrupts it
    end
end
end

function v = shifted(v, o)
v.origin = o;
v.box = v.box + [o o];
v.label = moved(v.label, o);
v.zooms = moved(v.zooms, o);
if ~isempty(v.labelBox)
    v.labelBox = v.labelBox + [o o];
end
for k = 1:numel(v.cuts)
    v.cuts(k).line = v.cuts(k).line + o;
    v.cuts(k).letters = v.cuts(k).letters + o;
    v.cuts(k).arrows = v.cuts(k).arrows + [o o];
end
end

% ---------------------------------------------------------------- the fixed parts of a sheet

function F = fixedParts(sheet, paper, mm)
% Title block, table and notes; one struct for each way to place the table: in the upper
% right corner, or on the title block.
area = [mm.margin_left, mm.margin_other, paper - mm.margin_other];
title = [area(3) - mm.title_width, area(2), area(3), area(2) + mm.title_height];
h = mm.text_dim;
width = min(title(1) - area(1) - 8, 240);
lines = {};
for k = 1:numel(sheet.notes)
    lines = [lines, broken(sprintf('%d. %s', k, sheet.notes{k}), width, h)]; %#ok<AGROW>
end
row = 1.65 * h;
n = numel(lines) + 1;
wide = max(cellfun(@(t) gbd.cad.drw.textWidth(t, h), lines));
note = [area(1:2) + 4, area(1) + 4 + wide, area(2) + 4 + n * row];
F = struct('area', area, 'titleRect', title, 'tableRect', [], 'noteRect', note, 'noteLines', {lines});
if ~isempty(sheet.bom)
    [w, tall] = deal(sum(sheet.bom.widths), sheet.bom.tall);
    F(1).tableRect = [area(3) - w, title(4), area(3), title(4) + tall];
elseif ~isempty(sheet.gearTable)
    [w, tall] = tableSize(sheet.gearTable, sheet.lang, mm);
    F(2) = F(1);
    F(1).tableRect = [area(3) - w, area(4) - tall, area(3:4)];
    F(2).tableRect = [area(3) - w, title(4), area(3), title(4) + tall];
end
end

function lines = broken(text, width, h)
% A note in lines of at most this width; the next ones are set in under the first word.
words = strsplit(text, ' ');
lines = {words{1}}; %#ok<CCAT1>
for w = words(2:end)
    longer = [lines{end} ' ' w{1}];
    if gbd.cad.drw.textWidth(longer, h) > width
        lines{end + 1} = ['    ' w{1}]; %#ok<AGROW>
    else
        lines{end} = longer;
    end
end
end

% ---------------------------------------------------------------- the places of the views

function q = placed(A, F, mm)
% The first way of placing the table that leaves room for all views, the one with the wider
% margins of two; [] when a view has no place. All views in one row on one axis come first;
% where a row has no room, the free views go wherever there is some.
FREE = 5;                                  % mm between the box of a view and all else
AMPLE = 8;                                 % mm of margin with which a row is taken at once
WIDEST = 25;                               % mm, a wider margin is no better
q = [];
score = -Inf;
box = vertcat(A.V.box);
n = size(box, 1);
side = {A.V.side};
aligned = [find(strcmp(side, 'left')), 1, find(strcmp(side, 'right'))];
rows = {[aligned, find(strcmp(side, 'free'))], aligned};
if numel(rows{1}) == numel(aligned)
    rows(2) = [];
end
for i = 1:numel(rows)
    order = rows{i};
    if i > 1 && score >= AMPLE
        break
    end
    for f = F
        walls = [f.titleRect; f.tableRect; f.noteRect];
        for more = [16 8 0]
            rel = nan(n, 2);
            rel(order(1), :) = [0 0];
            for j = 2:numel(order)
                [a, b] = deal(order(j - 1), order(j));
                gap = FREE + 3;
                if j <= numel(aligned)
                    gap = max(FREE, mm.view_gap - bandBetween(A.V(a), A.V(b)));
                end
                rel(b, :) = [rel(a, 1) + box(a, 3) + gap + more - box(b, 1), 0];
            end
            group = box(order, :) + rel(order, [1 2 1 2]);
            whole = around(group);
            room = f.area + [1 1 -1 -1] * FREE + [-whole(1:2), -whole(3:4)];
            if any(room(3:4) < room(1:2))
                continue
            end
            [x, y] = meshgrid(linspace(room(1), room(3), 1 + ceil((room(3) - room(1)) / 4)), ...
                linspace(room(2), room(4), 1 + ceil((room(4) - room(2)) / 4)));
            at = [x(:), y(:)];
            margin = inf(size(at, 1), 1);
            for g = group.'
                b = g.' + at(:, [1 2 1 2]);
                margin = min([margin, b(:, 1:2) - f.area(1:2), f.area(3:4) - b(:, 3:4)], [], 2);
                for w = walls.'
                    apart = max([w(1) - b(:, 3), b(:, 1) - w(3), w(2) - b(:, 4), b(:, 2) - w(4)], [], 2);
                    margin = min(margin, apart);
                end
            end
            good = find(margin >= FREE - 1e-9);
            [~, best] = sort(margin(good), 'descend');
            list = good(best(1:min(end, 40)));
            if numel(order) < n && ~isempty(good) % and the corners, which leave the most room beside
                corner = at(good, :) * [1 1 -1 -1; 1 -1 1 -1];
                [~, most] = max(corner, [], 1);
                list = [list; good(most(:))]; %#ok<AGROW>
            end
            for k = reshape(list, 1, [])
                m = min(margin(k), WIDEST);
                if m <= score
                    continue
                end
                [origin, ok, m] = freeViews(rel + at(k, :), box, f, walls, m, FREE);
                if ok && m > score
                    score = m;
                    usable = areaOf(f.area) - sum(arrayfun(@(k) areaOf(walls(k, :)), 1:size(walls, 1)));
                    used = areaOf(around(box(aligned, :) + origin(aligned, [1 2 1 2]))) ...
                        + sum(arrayfun(@(k) areaOf(box(k, :)), setdiff(1:n, aligned)));
                    q = struct('A', A, 'F', f, 'origin', origin, 'fill', used / usable, 'scale', NaN, 'paper', NaN, 'clear', false);
                    break
                end
            end
        end
    end
end
end

function b = around(boxes)
% The box round all boxes.
b = [min(boxes(:, 1:2), [], 1), max(boxes(:, 3:4), [], 1)];
end

function [origin, ok, m] = freeViews(origin, box, f, walls, m, FREE)
% The views without a place yet (NaN), each at the widest one that is left.
ok = true;
for k = find(isnan(origin(:, 1))).'
    done = ~isnan(origin(:, 1));
    taken = [walls; box(done, :) + origin(done, [1 2 1 2])];
    room = f.area + [1 1 -1 -1] * FREE + [-box(k, 1:2), -box(k, 3:4)];
    if any(room(3:4) < room(1:2))
        ok = false;
        return
    end
    [x, y] = meshgrid(linspace(room(1), room(3), 1 + ceil((room(3) - room(1)) / 5)), ...
        linspace(room(2), room(4), 1 + ceil((room(4) - room(2)) / 5)));
    b = box(k, :) + [x(:), y(:), x(:), y(:)];
    margin = min([b(:, 1:2) - f.area(1:2), f.area(3:4) - b(:, 3:4)], [], 2);
    for w = taken.'
        margin = min(margin, max([w(1) - b(:, 3), b(:, 1) - w(3), w(2) - b(:, 4), b(:, 2) - w(4)], [], 2));
    end
    [widest, i] = max(margin);
    ok = widest >= FREE - 1e-9;
    if ~ok
        return
    end
    m = min(m, widest);
    origin(k, :) = [x(i), y(i)];
end
end

function g = bandBetween(a, b)
% The room dimensions and marks already keep between the outlines of two views, a on the left.
g = a.box(3) - max(a.mask(:, 3)) * a.scale + min(b.mask(:, 1)) * b.scale - b.box(1);
end

function origin = forced(A, area, mm)
% The views in a row from the upper left corner, whatever they cover.
x = area(1) + 5;
origin = zeros(numel(A.V), 2);
for k = 1:numel(A.V)
    b = A.V(k).box;
    origin(k, :) = [x - b(1), area(4) - 5 - A.V(1).box(4)];
    x = x + b(3) - b(1) + mm.view_gap;
end
end

function a = areaOf(r)
a = (r(3) - r(1)) * (r(4) - r(2));
end
