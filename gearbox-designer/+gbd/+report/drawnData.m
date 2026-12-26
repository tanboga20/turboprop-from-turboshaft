function D = drawnData(fig, lang, opts)
%DRAWNDATA The numbers of a drawing as data sets.
%   D = gbd.report.drawnData(fig, lang)
%   D = gbd.report.drawnData(..., 'Id', id, 'Title', {tr, en}, 'Tool', {tr, en})
%
%   fig is a figure, an axes, or a drawing function @(ax, lang) as the figures of a
%   calculator are (gbd.calc.validateOut). A function is drawn on a hidden figure in both
%   languages, so its headings are in both; the headings of a figure or an axes are those
%   it shows in lang, in both languages of the data set.
%   D has one data set (gbd.report.dataset, origin 'drawn') per axes that holds numbers:
%     - lines, points, bars, stairs, stems, areas, error bars, surfaces and limit lines
%       (xline, yline), with the name each has in the legend;
%     - curves over the same x as one column each beside x; otherwise one row per point
%       with the name of its curve in the first column;
%     - the heading and unit of a column from the label of its axis, 'Kuvvet [N]' or
%       'Kuvvet (N)'; bars with names on their axis have those names in place of numbers.
%   A flat filled shape gives the corners of its outline, an empty row between two shapes of
%   the same name. A mesh, a body in space or a frame gives no numbers here, and the note
%   says that such shapes are left out: the calculator gives the numbers behind them itself
%   (out.data, gbd.report.calcDatasets). Texts and images hold no table of numbers. Points that are nowhere (NaN) at the ends
%   of a curve, and curves without a point, are left out.

arguments
    fig
    lang
    opts.Id = 'drawing'
    opts.Title (1, 2) cell = {'', ''}
    opts.Tool (1, 2) cell = {'', ''}
end
if isa(fig, 'function_handle')
    [tr, titleTr] = drawnIn(fig, 'tr');
    [en, titleEn] = drawnIn(fig, 'en');
    if isempty(opts.Title{1})
        opts.Title = {titleTr, titleEn};
    end
else
    ax = fig;
    if ~isgraphics(fig, 'axes')
        ax = flipud(findobj(fig, 'Type', 'axes'));
    end
    tr = everyAxes(ax, lang);
    en = tr;
end
kept = [];
if ~isempty(tr)
    kept = find(~cellfun(@isempty, {tr.series}));
end
D = repmat(gbd.report.dataset('x', {'', ''}, {'', ''}, table()), 1, 0);
for n = 1:numel(kept)
    a = {tr(kept(n)), en(kept(n))};
    title = opts.Title;
    for j = 1:2
        if ~isempty(a{j}.title) && (isempty(title{j}) || numel(kept) > 1)
            title{j} = strtrim(regexprep([title{j} ': ' a{j}.title], '^: ', ''));
        end
    end
    if isempty(title{1})
        title = both('dataset_drawing');
    end
    if numel(kept) > 1 && n > 1 && any(strcmp(title{1}, {D.title_tr}))
        title = strcat(title, {sprintf(' (%d)', n)});
    end
    id = opts.Id;
    if numel(kept) > 1
        id = sprintf('%s_%d', id, n);
    end
    D(end + 1) = ofAxes(a, id, title, opts.Tool); %#ok<AGROW>
end
end

% ---------------------------------------------------------------- reading a drawing

function [A, title] = drawnIn(draw, lang)
% The contents of the axes a drawing function fills in lang, and the title it gives.
fig = figure('Visible', 'off', 'HandleVisibility', 'off');
closer = onCleanup(@() close(fig));
title = '';
if nargout(draw) == 0
    draw(axes('Parent', fig), lang);
else
    title = draw(axes('Parent', fig), lang);
end
if ~(ischar(title) || isstring(title))
    title = '';
end
title = plain(title);
A = everyAxes(flipud(findobj(fig, 'Type', 'axes')), lang);
end

function A = everyAxes(ax, lang)
A = arrayfun(@(a) contents(a, lang), reshape(ax, 1, []), 'UniformOutput', false);
A = [A{:}];
end

function A = contents(ax, lang)
% The curves of an axes: their names, points and the rulers they belong to.
A = struct('title', plain(ax.Title.String), 'x', axisOf(ax.XAxis(1), ax.XLabel), 'y', {{}}, 'z', [], ...
    'series', [], 'filled', 0);
SIDE = {'left', 'right'};
sides = numel(ax.YAxis);
shown = ax.YAxisLocation;
series = struct('name', {}, 'x', {}, 'y', {}, 'z', {}, 'side', {}, 'limit', {}, 'flat', {});
for s = 1:sides
    if sides == 2
        yyaxis(ax, SIDE{s});
    end
    A.y{s} = axisOf(ax.YAxis(s), ax.YLabel);
    for h = reshape(flipud(ax.Children), 1, [])
        [one, filled] = seriesOf(h, lang, numel(series) + 1);
        for k = 1:numel(one)
            one(k).side = s;
        end
        A.filled = A.filled + filled;
        series = [series, one]; %#ok<AGROW>
    end
end
if sides == 2
    yyaxis(ax, shown);                              % the side that was active
end
if any(~arrayfun(@(s) isempty(s.z), series))
    A.z = axisOf(ax.ZAxis, ax.ZLabel);
end
A.series = series;
end

function a = axisOf(ruler, label)
% The heading and unit of an axis, and its names when it has names in place of numbers.
text = plain(label.String);
t = regexp(text, '^(.*?)\s*[\[(]([^\[\]()]*)[\])]\s*$', 'tokens', 'once');
if isempty(t) || isempty(t{1})
    t = {text, ''};
end
a = struct('label', t{1}, 'unit', t{2}, 'at', [], 'names', {{}});
if isprop(ruler, 'Categories')
    a.names = cellfun(@plain, cellstr(ruler.Categories(:)), 'UniformOutput', false);
    a.at = (1:numel(a.names)).';
elseif isa(ruler, 'matlab.graphics.axis.decorator.NumericRuler')
    names = cellstr(ruler.TickLabels);
    names = cellfun(@plain, names(:), 'UniformOutput', false);
    at = ruler.TickValues(:);
    named = ~cellfun(@isempty, regexp(names, '[A-Za-zΑ-Ωα-ωÇĞİÖŞÜçğıöşü]', 'once'));
    if strcmp(ruler.TickLabelsMode, 'manual') && any(named) && numel(names) >= numel(at)
        a.at = at;
        a.names = names(1:numel(at));
    end
end
end

function [s, filled] = seriesOf(h, lang, no)
% The points of one object; none for an object without numbers. filled is 1 for a filled
% shape.
s = struct('name', {}, 'x', {}, 'y', {}, 'z', {}, 'side', {}, 'limit', {}, 'flat', {});
filled = 0;
if strcmp(char(h.Visible), 'off')
    return
end
if isa(h, 'matlab.graphics.primitive.Group') || isa(h, 'matlab.graphics.primitive.Transform')
    for c = reshape(flipud(h.Children), 1, [])
        [more, f] = seriesOf(c, lang, no + numel(s));
        s = [s, more]; %#ok<AGROW>
        filled = filled + f;
    end
    return
end
z = [];
limit = '';
flat = false;
switch h.Type
    case {'line', 'scatter', 'stem', 'errorbar', 'area', 'stair'}
        [x, y] = deal(numbers(h.XData), numbers(h.YData));
        if isprop(h, 'ZData') && ~isempty(h.ZData)
            z = numbers(h.ZData);
        end
        if strcmp(h.Type, 'errorbar') && ~isempty(h.YNegativeDelta)
            s(end + 1) = seriesAt([nameOf(h, lang, no) ' −'], x, y - numbers(h.YNegativeDelta), []);
            s(end + 1) = seriesAt([nameOf(h, lang, no) ' +'], x, y + numbers(h.YPositiveDelta), []);
        end
    case 'bar'
        [x, y] = deal(numbers(h.XData), numbers(h.YData));
        flat = strcmp(char(h.Horizontal), 'on');
    case 'histogram'
        edges = numbers(h.BinEdges);
        [x, y] = deal((edges(1:end - 1) + edges(2:end)) / 2, numbers(h.Values));
    case 'surface'
        [x, y, z] = deal(double(h.XData), double(h.YData), double(h.ZData));
        if isvector(x)
            [x, y] = meshgrid(x, y);
        end
        [x, y, z] = deal(x(:), y(:), z(:));
    case 'constantline'
        limit = char(h.InterceptAxis);
        [x, y] = deal(NaN, double(h.Value));
        if strcmp(limit, 'x')
            [x, y] = deal(y, x);
        end
    case 'patch'
        [x, y] = outline(h);
        if isempty(x)
            filled = 1;
            return
        end
    case {'rectangle', 'polygon'}
        filled = 1;
        return
    otherwise
        return
end
one = seriesAt(nameOf(h, lang, no), x, y, z);
if strcmp(h.Type, 'patch') && isempty(plain(h.DisplayName))
    one.name = sprintf(gbd.ui.str('dataset_area', lang), no);
end
one.limit = limit;
one.flat = flat;
if flat                                             % a bar lying down: its value along x
    [one.x, one.y] = deal(one.y, one.x);
end
if any(isfinite(one.x) | isfinite(one.y))
    s = [one, s];
end
end

function [x, y] = outline(h)
% The corners of a flat filled shape, each of its faces followed by an empty row; none for a
% body in space or a mesh of more than a hundred faces.
[x, y] = deal(zeros(0, 1));
V = double(h.Vertices);
F = double(h.Faces);
if isempty(F) || size(F, 1) > 100 || size(V, 2) > 2 && any(V(:, 3) ~= V(1, 3))
    return
end
for k = 1:size(F, 1)
    f = F(k, isfinite(F(k, :)));
    x = [x; V(f, 1); NaN]; %#ok<AGROW>
    y = [y; V(f, 2); NaN]; %#ok<AGROW>
end
end

function s = seriesAt(name, x, y, z)
% A curve without the points that are nowhere at its two ends.
there = isfinite(x) | (isinf(x) & ~isnan(y));
there = there & (~isnan(y) | numel(y) == 1);
if numel(x) == 1
    there = true;
end
keep = false(size(x));
keep(find(there, 1):find(there, 1, 'last')) = true;
if ~isempty(z)
    z = z(keep);
end
s = struct('name', name, 'x', x(keep), 'y', y(keep), 'z', z, 'side', 1, 'limit', '', 'flat', false);
end

function name = nameOf(h, lang, no)
% The name of a curve: that of the legend, or of a limit line its label, or its number.
name = '';
if isprop(h, 'DisplayName')
    name = plain(h.DisplayName);
end
if isempty(name) && isprop(h, 'Label') && strcmp(h.Type, 'constantline')
    name = plain(h.Label);
end
if isempty(name) && strcmp(h.Type, 'constantline')
    name = gbd.ui.str('dataset_limit', lang);
elseif isempty(name)
    name = sprintf(gbd.ui.str('dataset_series', lang), no);
end
end

% ---------------------------------------------------------------- the table of an axes

function d = ofAxes(a, id, title, tool)
% The data set of an axes read in both languages: a{1} in Turkish, a{2} in English.
S = a{1}.series;
E = a{2}.series;
note = both('dataset_drawn_note');
if a{1}.filled > 0
    note = strcat(note, {' '}, both('dataset_drawn_filled'));
end
xs = headed(a, 'x', 1);
free = strcmp({S.limit}, '');
surface = any(~cellfun(@isempty, {S.z}));
first = find(free, 1);
together = ~surface && any(free) && ~any(strcmp({S.limit}, 'x')) && ...
    all(cellfun(@(x) isequaln(x, S(first).x), {S(free).x})) && all([S.side] == S(1).side);
if together
    % one column per curve beside the common x
    n = numel(S(first).x);
    [T, labels, units] = deal(table(), {xs.label}, {xs.unit});
    T.x = named(S(first).x, xs);
    ys = headed(a, 'y', S(1).side);
    for k = 1:numel(S)
        if free(k)
            T.(sprintf('y%d', k)) = named(S(k).y, ys);
        else
            T.(sprintf('y%d', k)) = repmat(S(k).y, n, 1);
        end
        labels{end + 1} = curveLabel(ys.label, S(k).name, E(k).name, numel(S)); %#ok<AGROW>
        units{end + 1} = ys.unit; %#ok<AGROW>
    end
else
    % one row per point, the name of its curve first
    n = arrayfun(@(s) numel(s.x), S);
    name = arrayfun(@(k) repmat({{S(k).name, E(k).name}}, n(k), 1), 1:numel(S), 'UniformOutput', false);
    T = table(vertcat(name{:}), 'VariableNames', {'curve'});
    labels = {both('dataset_col_curve'), xs.label};
    units = {'', xs.unit};
    T.x = named(vertcat(S.x), xs);
    for side = unique([S.side])
        ys = headed(a, 'y', side);
        y = arrayfun(@(s) valueOn(s, side), S, 'UniformOutput', false);
        T.(sprintf('y%d', side)) = named(vertcat(y{:}), ys);
        labels{end + 1} = ys.label; %#ok<AGROW>
        units{end + 1} = ys.unit; %#ok<AGROW>
    end
    if surface
        zs = headed(a, 'z', 1);
        z = arrayfun(@heightOf, S, 'UniformOutput', false);
        T.z = vertcat(z{:});
        labels{end + 1} = zs.label;
        units{end + 1} = zs.unit;
    end
end
d = gbd.report.dataset(id, title, note, T, 'Labels', distinct(labels), 'Units', units, 'Origin', 'drawn', 'Tool', tool);
end

function h = headed(a, axis, side)
% The heading {tr, en}, the unit and the names of an axis; without a label the word for a
% name when it has names, else its letter.
one = a{1}.(axis);
two = a{2}.(axis);
if iscell(one)
    [one, two] = deal(one{side}, two{side});
end
if isempty(one)
    [one, two] = deal(struct('label', '', 'unit', '', 'at', [], 'names', {{}}));
end
h = struct('label', {{one.label, two.label}}, 'unit', one.unit, 'at', one.at, 'names', {{one.names, two.names}});
for j = 1:2
    if isempty(h.label{j}) && ~isempty(h.at)        % names stand on the axis
        t = both('dataset_col_name');
        h.label{j} = t{j};
    elseif isempty(h.label{j})
        h.label{j} = axis;
        if side == 2
            h.label{j} = [axis '2'];
        end
    end
end
end

function c = named(v, h)
% The values of an axis, or their names in both languages when the axis has names at them.
c = v;
if isempty(h.at)
    return
end
[at, k] = ismember(round(v, 9), round(h.at, 9));
if all(at | isnan(v))
    c = repmat({{'', ''}}, numel(v), 1);
    for i = find(at).'
        c{i} = {h.names{1}{k(i)}, h.names{2}{k(i)}};
    end
end
end

function y = valueOn(s, side)
% The y values of a curve in the column of its own axis, nothing in the other's.
y = s.y;
if s.side ~= side
    y = NaN(size(y));
end
end

function z = heightOf(s)
z = s.z;
if isempty(z)
    z = NaN(size(s.x));
end
end

function L = curveLabel(label, tr, en, n)
% The heading of a curve's column: its axis, and its name when there are several.
L = label;
if n > 1
    L = {[label{1} ': ' tr], [label{2} ': ' en]};
end
end

function labels = distinct(labels)
% Headings that no two columns share: a further one of the same words has a number.
for j = 1:2
    seen = {};
    for k = 1:numel(labels)
        base = labels{k}{j};
        n = 1;
        while any(strcmp(labels{k}{j}, seen))
            n = n + 1;
            labels{k}{j} = sprintf('%s (%d)', base, n);
        end
        seen{end + 1} = labels{k}{j}; %#ok<AGROW>
    end
end
end

% ---------------------------------------------------------------- helpers

function v = numbers(v)
v = double(v(:));
end

function s = plain(s)
% A text of a drawing as a reader sees it: its lines joined, its TeX symbols plain.
s = strtrim(strjoin(cellstr(s), ' '));
s = strrep(s, '\circ', '°');
s = regexprep(gbd.ui.prose(s, 'plain'), '\^\{?°\}?', '°');
s = strrep(regexprep(s, '\\(it|bf|rm|sl)\s?|[{}]', ''), '_', '');
end

function t = both(key)
t = {gbd.ui.str(key, 'tr'), gbd.ui.str(key, 'en')};
end
