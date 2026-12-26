function verifySheet(tc, s)
%VERIFYSHEET What holds for the layout of every sheet of gbd.cad.drawingPlan, by what is drawn.
%   verifySheet(tc, s): nothing stands outside the frame; views, title block, table and notes
%   do not overlap; no text, frame, sign or balloon lies on another one or, but for the sizes
%   inside a view, on the part; no dimension line, leader or cut line runs through one of them;
%   the name of a section stands above everything of its view; no leader goes through a cut face,
%   but for that of an axis whose diameter is measured inside its bore; none lies on the line
%   of a dimension it does not belong to; and each ends on a drawn edge or on a line that extends
%   one.
%
%   Shared helper of the tests (not a test itself).

a = s.area + [-1 -1 1 1] * 1e-6;
b = [gbd.cad.drw.bounds(everything(s)); vertcat(s.views.box)];
for d = s.dims
    b(end + 1, :) = textBox(d); %#ok<AGROW>
end
tc.verifyTrue(all(b(:, 1) >= a(1) & b(:, 2) >= a(2) & b(:, 3) <= a(3) & b(:, 4) <= a(4)), [s.partId ': outside the frame']);

[boxes, names, ofView] = signs(s);
blocks = [s.titleRect; s.tableRect; s.noteRect; vertcat(s.views.box)];
tc.verifyEmpty(pairs(blocks, blocks, true), [s.partId ': blocks']);
hit = pairs(boxes, boxes, true);
tc.verifyEmpty(hit, sprintf('%s: %s', s.partId, strjoin(names(hit), ' / ')));

% outside the part; the signs of a bore may stand inside the hollow part, clear of the cut faces
body = zeros(0, 4);
faces = {};
for v = s.views
    body = [body; v.mask * v.scale + v.origin([1 2 1 2])]; %#ok<AGROW>
    for q = v.hatch
        faces{end + 1} = polyshape(q{1} * v.scale + v.origin(1:2)); %#ok<AGROW>
    end
end
isBore = arrayfun(@(d) strcmp(d.place{1}, 'bore'), s.dims);
isIn = arrayfun(@(d) strcmp(d.place{1}, 'in'), s.dims);
ofBore = arrayfun(@(m) m.dim > 0 && isBore(max(m.dim, 1)), s.marks);
within = ofBore | arrayfun(@(m) isequal(m.inner, true), s.marks);
inside = [isBore, within, false(1, numel(names) - numel(isBore) - numel(ofBore))];
exempt = [isIn, false(1, numel(names) - numel(isIn))];
which = find(~inside & ~exempt);
hit = pairs(boxes(which, :), body, false);
tc.verifyEmpty(hit, sprintf('%s on the part: %s', s.partId, strjoin(names(which(hit(:, 1))), ' ')));
for k = find(inside & ~any(isnan(boxes), 2).')
    b = polyshape(boxes(k, [1 3 3 1]), boxes(k, [2 2 4 4]));
    common = cellfun(@(q) area(intersect(b, q)), faces);          % mm² of the sheet
    tc.verifyLessThan(max([common, 0]), 1e-3, sprintf('%s on a cut face: %s', s.partId, names{k}));
end

[lines, owner] = strokes(s);
for k = 1:size(boxes, 1)
    for j = find(~strcmp(owner, names{k}))
        tc.verifyFalse(runsInto(lines(j, :), boxes(k, :)), ...
            sprintf('%s: the line of %s runs through %s', s.partId, owner{j}, names{k}));
    end
end

for k = find(~cellfun(@isempty, {s.marks.leader}))
    L = s.marks(k).leader;
    for j = setdiff(1:numel(s.dims), s.marks(k).dim)
        q = s.dims(j).line;
        [i, n] = ndgrid(1:size(L, 1) - 1, 1:size(q, 1) - 1);
        on = arrayfun(@(i, n) runsAlong(L(i:i + 1, :), q(n:n + 1, :)), i, n);
        tc.verifyFalse(any(on(:)), sprintf('%s: the leader of %s lies on the line of %s %s', s.partId, ...
            s.marks(k).surfaceId, s.dims(j).id, s.dims(j).text));
    end
end

for v = s.views(~cellfun(@isempty, {s.views.labelBox}))
    own = strcmp(ofView, v.name) & ~strcmp(names, v.label.text);
    tc.verifyGreaterThanOrEqual(v.labelBox(2), max([boxes(own, 4); -Inf]) - 0.02, [s.partId ' ' v.label.text]);
end
for m = s.marks(~cellfun(@isempty, {s.marks.leader}) & ~(ofBore & arrayfun(@(m) ~m.onExt, s.marks)))
    v = s.views(strcmp({s.views.name}, m.view));
    L = m.leader;
    drawn = m.ext;
    if m.dim > 0
        drawn = [drawn; s.dims(m.dim).ext; s.dims(m.dim).line(1:end - 1, :), s.dims(m.dim).line(2:end, :)]; %#ok<AGROW>
    end
    for q = v.outline(strcmp({v.outline.type}, 'line') & strcmp({v.outline.style}, 'visible'))
        drawn(end + 1, :) = reshape((q.p * v.scale + v.origin).', 1, 4); %#ok<AGROW>
    end
    tc.verifyLessThan(offLines(L(end, :), drawn), 0.05, ...
        sprintf('%s: the leader of %s ends beside the part', s.partId, m.surfaceId));
    for k = 1:size(L, 1) - 1
        t = (0:0.2:norm(L(k + 1, :) - L(k, :)) - 0.6 * (k == size(L, 1) - 1)).';
        xy = L(k, :) + t * (L(k + 1, :) - L(k, :)) / norm(L(k + 1, :) - L(k, :));
        xy = (xy - v.origin) / v.scale;
        for q = v.hatch
            tc.verifyFalse(any(inpolygon(xy(:, 1), xy(:, 2), q{1}(:, 1), q{1}(:, 2))), ...
                sprintf('%s: the leader of %s goes through a cut face', s.partId, m.surfaceId));
        end
    end
end
end

% ---------------------------------------------------------------- what is drawn

function p = everything(s)
% Everything on a sheet but the texts of the dimensions.
mm = gbd.cad.drw.rules().mm;
p = s.prims;
for v = s.views
    p = [p, gbd.cad.drw.viewPrims(v, mm)]; %#ok<AGROW>
end
for d = s.dims
    p = [p, gbd.cad.drw.dimPrims(d, mm)]; %#ok<AGROW>
end
end

function b = textBox(d)
% The box of the text of a dimension, with the frame of a theoretically exact one.
h = gbd.cad.drw.rules().mm.text_dim;
half = [gbd.cad.drw.textWidth(d.text, h) + 0.7 * h * d.basic, h * (1 + 0.6 * d.basic)] / 2;
if d.turned
    half = fliplr(half);
end
b = [d.textAt - half, d.textAt + half];
end

function [b, names, view] = signs(s)
% The boxes of the texts, frames and signs round the views, with the view each belongs to.
b = zeros(0, 4);
[names, view] = deal({});
for d = s.dims
    b(end + 1, :) = textBox(d); %#ok<AGROW>
    names{end + 1} = [d.id ' ' d.text]; %#ok<AGROW>
    view{end + 1} = d.view; %#ok<AGROW>
end
for k = 1:numel(s.marks)
    b(end + 1, :) = s.marks(k).box; %#ok<AGROW>
    names{end + 1} = sprintf('mark %d (%s)', k, s.marks(k).surfaceId); %#ok<AGROW>
    view{end + 1} = s.marks(k).view; %#ok<AGROW>
end
for v = s.views
    if ~isempty(v.labelBox)
        b(end + 1, :) = v.labelBox; %#ok<AGROW>
        names{end + 1} = v.label.text; %#ok<AGROW>
        view{end + 1} = v.name; %#ok<AGROW>
    end
end
end

function far = offLines(at, q)
% How far the point [x y] is from the nearest of the lines [x1 y1 x2 y2].
v = q(:, 3:4) - q(:, 1:2);
t = min(1, max(0, sum((at - q(:, 1:2)) .* v, 2) ./ max(sum(v .^ 2, 2), eps)));
far = min([Inf; hypot(q(:, 1) + t .* v(:, 1) - at(1), q(:, 2) + t .* v(:, 2) - at(2))]);
end

function yes = runsAlong(p, q)
% True for two lines [x y; x y] in one direction, less than 1 mm apart over more than 1 mm.
e = (p(2, :) - p(1, :)) / norm(p(2, :) - p(1, :));
v = q - p(1, :);
t = v * e.';
off = v * [-e(2); e(1)];
yes = all(abs(off) < 1) && min(max(t), norm(p(2, :) - p(1, :))) - max(min(t), 0) > 1;
end

function [q, owner] = strokes(s)
% The lines of dimensions, leaders and cuts, rows [x1 y1 x2 y2], with the names of signs.
q = zeros(0, 4);
owner = {};
for v = s.views
    for c = v.cuts
        here = [c.line(1:2:end, :), c.line(2:2:end, :)];
        q = [q; here]; %#ok<AGROW>
        owner = [owner, repmat({['cut ' c.letter]}, 1, size(here, 1))]; %#ok<AGROW>
    end
end
for d = s.dims
    here = [d.line(1:end - 1, :), d.line(2:end, :); d.ext];
    q = [q; here]; %#ok<AGROW>
    owner = [owner, repmat({[d.id ' ' d.text]}, 1, size(here, 1))]; %#ok<AGROW>
end
for k = 1:numel(s.marks)
    m = s.marks(k);
    here = m.ext;
    if ~isempty(m.leader)
        here = [here; m.leader(1:end - 1, :), m.leader(2:end, :)]; %#ok<AGROW>
    elseif strcmp(m.kind, 'balloon')
        v = m.items(2, :) - m.items(1, :);
        r = gbd.cad.drw.rules().mm.balloon_d / 2;
        here = [here; m.items(1, :) + r * v / norm(v), m.items(2, :)]; %#ok<AGROW>
    end
    q = [q; here]; %#ok<AGROW>
    owner = [owner, repmat({sprintf('mark %d (%s)', k, m.surfaceId)}, 1, size(here, 1))]; %#ok<AGROW>
end
end

function list = pairs(P, Q, same)
% The rows of boxes in P and Q that overlap; same: two different ones of one list.
E = 0.02;
hit = P(:, 1) < Q(:, 3).' - E & P(:, 3) > Q(:, 1).' + E & P(:, 2) < Q(:, 4).' - E & P(:, 4) > Q(:, 2).' + E;
if same
    hit = triu(hit, 1);
end
[i, j] = find(hit);
list = [i(:), j(:)];
end

function yes = runsInto(q, b)
% A line through a box, looked at in steps of 0.2 mm.
n = max(2, ceil(hypot(q(3) - q(1), q(4) - q(2)) / 0.2));
t = linspace(0, 1, n).';
xy = q(1:2) + t * (q(3:4) - q(1:2));
E = 0.05;
yes = any(xy(:, 1) > b(1) + E & xy(:, 1) < b(3) - E & xy(:, 2) > b(2) + E & xy(:, 2) < b(4) - E);
end
