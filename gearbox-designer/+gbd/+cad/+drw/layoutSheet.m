function sheet = layoutSheet(sheet, part, V, D, M, R)
%LAYOUTSHEET The size, the scale and the places of everything on the sheet of a part.
%   sheet = gbd.cad.drw.layoutSheet(sheet, part, V, D, M, R): V, D, M the views, dimensions
%   and marks (gbd.cad.drw.viewsOf, dimsOf, annotate), R the drawing rules. sheet comes with
%   lang, notes (cellstr) and gearTable, and leaves with
%     size 'A3', 'A2' or 'A1', paper [w h] and catiaPaper (its number in CATIA: 5, 4, 3)
%     scale, scaleText ('1:2')
%     area       the frame of the sheet [x0 y0 x1 y1], titleRect, tableRect ([] without a table)
%     noteRect, noteLines (the notes broken to its width)
%     views, dims, marks    in mm on the sheet
%     fill       the share of the views, with their dimensions and marks, in the area that
%                title block, table and notes leave
%     tried      size, scale, fill and clear (the first condition below) of each sheet tried
%     findings   sheet_overflow when the part does not fit on A1 at the smallest scale
%
%   The sheets are tried from the smallest, each with the largest scale of the series
%   (R.scales) at which every view has a place. The first is taken on which
%     - the thinnest wall and the shortest length are 2.5 mm wide on the paper (assumption of
%       the app: five thick lines, so that both edges and the hatch between them can be seen),
%     - and the part is drawn in full size or larger, or the views have a fill of
%       R.mm.main_view_fill.
%   The search ends there, but a sheet that has only the full size does not replace a smaller
%   one unless its fill is larger by a quarter. When no sheet has both, one that meets the
%   first condition is taken, else the one with the largest scale, and of two alike the
%   smaller sheet unless the other gains a quarter. All views count for the fill: the section
%   of a disc alone is a narrow strip that fills no sheet. The main view and the end view
%   stand side by side on one axis, view_gap apart, where the margins are widest.

PAPER = {'A3', [420 297], 5; 'A2', [594 420], 4; 'A1', [841 594], 3};
mm = R.mm;
CLEAR = 2.5;                               % mm on the paper
GAIN = 1.25;                               % the fill a larger sheet has to gain
kept = cell(1, numel(R.scales));
best = [];
thin = thinnest(part, D);
good = false;
tried = struct('size', {}, 'scale', {}, 'fill', {}, 'clear', {});
for i = 1:size(PAPER, 1)
    F = fixedParts(sheet, PAPER{i, 2}, mm);
    for k = 1:numel(R.scales)
        s = R.scales(k);
        span = [max(V(1).mask(:, 3)) - min(V(1).mask(:, 1)), max(V(1).mask(:, 4)) - min(V(1).mask(:, 2))] * s;
        if any(span + 2 * mm.dim_first > F(1).area(3:4) - F(1).area(1:2))
            continue
        end
        if isempty(kept{k})
            kept{k} = arranged(V, D, M, s, R, sheet.lang);
        end
        q = placed(kept{k}, F, mm);
        if isempty(q)
            continue
        end
        q.scale = s;
        q.paper = i;
        q.clear = thin * s >= CLEAR - 1e-9;
        filled = q.clear && q.fill >= mm.main_view_fill;
        good = filled || q.clear && s >= 1;
        tried(end + 1) = struct('size', PAPER{i, 1}, 'scale', s, 'fill', q.fill, 'clear', q.clear); %#ok<AGROW>
        if isempty(best) || filled || q.clear > best.clear || ~q.clear && ~best.clear && s > best.scale ...
                || q.clear == best.clear && q.fill > GAIN * best.fill
            best = q;
        end
        break
    end
    if good
        break
    end
end
if isempty(best)                           % it fits nowhere: A1, the smallest scale, and a finding
    i = size(PAPER, 1);
    F = fixedParts(sheet, PAPER{i, 2}, mm);
    A = arranged(V, D, M, R.scales(end), R, sheet.lang);
    best = struct('A', A, 'F', F(1), 'origin', forced(A, F(1).area, mm), 'fill', NaN, 'scale', R.scales(end), 'paper', i);
    name = {part.name_tr, part.name_en};
    msg = gbd.calc.shared.say('drwsheet_overflow', name, scaleText(R.scales(end)));
    sheet.findings(end + 1) = struct('code', 'sheet_overflow', 'msg_tr', msg{1}, 'msg_en', msg{2});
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
end

function t = thinnest(part, D)
% The shortest length and the thinnest wall of a part [mm], not below 2 mm: a smaller step is
% read off its dimension, not off the picture.
t = min([D(strcmp({D.kind}, 'linear')).nominal]);
p = part.params(ismember({part.params.name}, {'wall', 'web', 'rim', 'plate_t', 'flange_t'}));
t = max(2, min([t, p.value]));
end

% ---------------------------------------------------------------- the views at one scale

function A = arranged(V, D, M, s, R, lang)
% Every view with its dimensions and marks round it, in mm from its origin.
A = struct('V', V, 'D', D, 'M', M);
for f = {'prims', 'at', 'leader', 'box', 'ext', 'items', 'way', 'stem'}
    [A.M.(f{1})] = deal([]);
end
extra = {'cuts', 'label', 'labelBox'};
for f = extra
    [A.V.(f{1})] = deal([]);
end
for k = 1:numel(V)
    cuts = [];
    for c = V(strcmp({V.parent}, V(k).name))
        letter = c.label_tr(1);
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
    [v, d, marks] = arrangeView(A.V(k), A.D(mine), marks, cuts, s, R, lang);
    A.V(k) = v;
    A.D(mine) = d;
    for i = 1:numel(his)
        marks(i).dim = M(his(i)).dim;
        A.M(his(i)) = marks(i);
    end
end
for k = 1:numel(V)
    p = find(strcmp({V.name}, V(k).parent), 1);
    if ~isempty(p)
        q = A.V(p).cuts(strcmp({A.V(p).cuts.letter}, V(k).label_tr(1)));
        A.V(k).cut = q.line / s;
    end
end
end

function v = shifted(v, o)
v.origin = o;
v.box = v.box + [o o];
v.label = moved(v.label, o);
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
if ~isempty(sheet.gearTable)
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
right = strcmp(A.V(2).side, 'right');
between = max(FREE, mm.view_gap - bandBetween(A.V));
for count = unique([n 2], 'stable')
    if count < n && score >= AMPLE
        break
    end
    order = [1 2 3:count];
    if ~right
        order = [2 1 3:count];
    end
    for f = F
        walls = [f.titleRect; f.tableRect; f.noteRect];
        for more = [16 8 0]
            rel = zeros(count, 2);
            for i = 2:count
                [a, b] = deal(order(i - 1), order(i));
                gap = between;
                if i > 2
                    gap = FREE + 3;
                end
                rel(b, 1) = rel(a, 1) + box(a, 3) + gap + more - box(b, 1);
            end
            group = box(1:count, :) + rel(:, [1 2 1 2]);
            whole = around(group);
            room = f.area + [1 1 -1 -1] * FREE + [-whole(1:2), -whole(3:4)];
            if any(room(3:4) < room(1:2))
                continue
            end
            [x, y] = meshgrid(linspace(room(1), room(3), 1 + ceil((room(3) - room(1)) / 4)), ...
                linspace(room(2), room(4), 1 + ceil((room(4) - room(2)) / 4)));
            at = [x(:), y(:)];
            margin = inf(size(at, 1), 1);
            for k = 1:count
                b = group(k, :) + at(:, [1 2 1 2]);
                margin = min([margin, b(:, 1:2) - f.area(1:2), f.area(3:4) - b(:, 3:4)], [], 2);
                for w = walls.'
                    apart = max([w(1) - b(:, 3), b(:, 1) - w(3), w(2) - b(:, 4), b(:, 2) - w(4)], [], 2);
                    margin = min(margin, apart);
                end
            end
            good = find(margin >= FREE - 1e-9);
            [~, best] = sort(margin(good), 'descend');
            list = good(best(1:min(end, 40)));
            if count < n && ~isempty(good) % and the corners, which leave the most room beside
                corner = at(good, :) * [1 1 -1 -1; 1 -1 1 -1];
                [~, most] = max(corner, [], 1);
                list = [list; good(most(:))]; %#ok<AGROW>
            end
            for i = reshape(list, 1, [])
                m = min(margin(i), WIDEST);
                if m <= score
                    continue
                end
                [origin, ok, m] = freeViews(rel + at(i, :), box, f, walls, m, FREE);
                if ok && m > score
                    score = m;
                    usable = areaOf(f.area) - sum(arrayfun(@(k) areaOf(walls(k, :)), 1:size(walls, 1)));
                    used = areaOf(around(group(1:2, :))) + sum(arrayfun(@(k) areaOf(box(k, :)), 3:n));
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
% The views that need not line up, each at the widest place that is left.
ok = true;
for k = size(origin, 1) + 1:size(box, 1)
    walls = [walls; box(1:k - 1, :) + origin(1:k - 1, [1 2 1 2])]; %#ok<AGROW>
    room = f.area + [1 1 -1 -1] * FREE + [-box(k, 1:2), -box(k, 3:4)];
    if any(room(3:4) < room(1:2))
        ok = false;
        return
    end
    [x, y] = meshgrid(linspace(room(1), room(3), 1 + ceil((room(3) - room(1)) / 5)), ...
        linspace(room(2), room(4), 1 + ceil((room(4) - room(2)) / 5)));
    b = box(k, :) + [x(:), y(:), x(:), y(:)];
    margin = min([b(:, 1:2) - f.area(1:2), f.area(3:4) - b(:, 3:4)], [], 2);
    for w = walls.'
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

function g = bandBetween(V)
% The room dimensions and marks already keep between the outlines of the main and end view.
edge = @(v, k) [min(v.mask(:, 1)), max(v.mask(:, 3))] * v.scale * [k == 1; k == 2];
if strcmp(V(2).side, 'right')
    g = V(1).box(3) - edge(V(1), 2) + edge(V(2), 1) - V(2).box(1);
else
    g = edge(V(1), 1) - V(1).box(1) + V(2).box(3) - edge(V(2), 2);
end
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

function s = scaleText(x)
s = sprintf('1:%g', 1 / x);
if x >= 1
    s = sprintf('%g:1', x);
end
end
