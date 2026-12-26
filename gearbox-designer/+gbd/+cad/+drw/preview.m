function h = preview(ax, sheet, opts)
%PREVIEW A sheet in axes, drawn by MATLAB from the list that CATIA draws from.
%   h = gbd.cad.drw.preview(ax, sheet)
%   h = gbd.cad.drw.preview(ax, sheet, opts)
%     ax      axes or uiaxes. They are emptied; the sheet fills them without being stretched
%     sheet   an element of the sheets of gbd.cad.drawingPlan, already in its language
%     opts    rules   gbd.cad.drw.rules()
%             ink     colour of the lines and texts, black
%             paper   colour of the paper, white
%   h has the fields
%     paper   the sheet of paper, tag 'paper'
%     prims   an object for each element of sheet.prims, tag 'prim:<k>'
%     views, dims   a group for each, tags 'view:<name>' and 'dim:<id>'
%     fit     a function without arguments that sets texts and lines anew to the size of the
%             axes. It is called by itself when the axes change their size or their limits
%
%   A millimetre of the sheet is as long for a letter or the width of a line as for a
%   dimension, at every size of the axes and when the reader zooms in. A line stays at least
%   half a pixel wide, so that it can be seen. The dimensions have the look of the ISO style of
%   CATIA: arrows, extension lines, the text over the line.

if nargin < 3 || isempty(opts)
    opts = struct();
end
given = struct('rules', [], 'ink', [0 0 0], 'paper', [1 1 1]);
for f = fieldnames(given).'
    if ~isfield(opts, f{1}) || isempty(opts.(f{1}))
        opts.(f{1}) = given.(f{1});
    end
end
if isempty(opts.rules)
    opts.rules = gbd.cad.drw.rules();
end
delete(getappdata(ax, 'gbdPreview'));
cla(ax);
W = sheet.paper;
set(ax, 'XLim', [0 W(1)], 'YLim', [0 W(2)], 'DataAspectRatio', [1 1 1], 'Visible', 'off', 'Clipping', 'on');
h.paper = patch(ax, 'XData', W(1) * [0 1 1 0], 'YData', W(2) * [0 0 1 1], 'FaceColor', opts.paper, ...
    'EdgeColor', opts.ink, 'LineWidth', 0.5, 'Tag', 'paper');

[p, turn, group, tags] = allOf(sheet, opts.rules.mm);
n = numel(sheet.prims);
groups = gobjects(1, numel(tags) - n);
for k = 1:numel(groups)
    groups(k) = hggroup(ax, 'Tag', tags{n + k});
end
isText = strcmp({p.type}, 'text');
width = [p.lw];
lines = gobjects(1, 0);                        % the lines and how wide each is [mm]
wide = zeros(1, 0);

% an element of the list is an object of its own
xy = cellfun(@pathOf, num2cell(p(~isText)), 'UniformOutput', false);
at = find(~isText);
own = at <= n;
h.prims = gobjects(1, n);
for m = unique(cellfun(@(q) size(q, 1), xy(own)))      % those of one length are made together
    k = find(own & cellfun(@(q) size(q, 1), xy) == m);
    all_ = cat(3, xy{k});
    made = line(ax, reshape(all_(:, 1, :), m, []), reshape(all_(:, 2, :), m, []), 'Color', opts.ink);
    h.prims(at(k)) = made;
    lines = [lines, made.']; %#ok<AGROW>
    wide = [wide, width(at(k))]; %#ok<AGROW>
end
% those of a view or a dimension are one line for each width
for g = 1:numel(groups)
    in = group(at) == n + g;
    for w = unique(width(at(in)))
        q = cellfun(@(s) [s; NaN NaN], xy(in & width(at) == w), 'UniformOutput', false);
        q = vertcat(q{:});
        lines(end + 1) = line(groups(g), q(:, 1), q(:, 2), 'Color', opts.ink); %#ok<AGROW>
        wide(end + 1) = w; %#ok<AGROW>
    end
end
SIDE = struct('l', 'left', 'c', 'center', 'r', 'right');
k = find(isText);
texts = gobjects(1, numel(k));
tall = zeros(1, numel(k));
for j = 1:numel(k)
    q = p(k(j));
    in = ax;
    if k(j) > n
        in = groups(group(k(j)) - n);
    end
    b = baseLine(q, turn(k(j)));
    [~, tall(j)] = gbd.cad.drw.textWidth(q.text, q.h);
    texts(j) = text(in, b(1), b(2), q.text, 'FontName', 'Arial', 'FontUnits', 'pixels', 'Rotation', turn(k(j)), ...
        'Interpreter', 'none', 'HorizontalAlignment', SIDE.(q.anchor(1)), 'VerticalAlignment', 'baseline', ...
        'Color', opts.ink, 'Clipping', 'on');
    if k(j) <= n
        h.prims(k(j)) = texts(j);
    end
end
set(h.prims, {'Tag'}, tags(1:n).');
isView = startsWith(tags(n + 1:end), 'view:');
[h.views, h.dims] = deal(groups(isView), groups(~isView));
h.fit = @fit;
last = NaN;
fit();
setappdata(ax, 'gbdPreview', [addlistener(ax, 'SizeChanged', @(~, ~) fit()), ...
    addlistener(ax, {'XLim', 'YLim'}, 'PostSet', @(~, ~) fit())]);

    function fit()
        if ~isgraphics(ax) || ~isgraphics(h.paper)
            return
        end
        box = hgconvertunits(ancestor(ax, 'figure'), ax.InnerPosition, ax.Units, 'pixels', ax.Parent);
        s = min(box(3:4) ./ [diff(ax.XLim), diff(ax.YLim)]);       % pixels to the mm
        if ~(s > 0) || s == last
            return
        end
        last = s;
        for t = unique(tall)
            set(texts(tall == t), 'FontSize', t * s);
        end
        point = 72 / get(groot, 'ScreenPixelsPerInch');
        for t = unique(wide)
            set(lines(wide == t), 'LineWidth', max(t * s, 0.5) * point);
        end
    end
end

function xy = pathOf(q)
% The points of a line, a circle or an arc, one every 3° at most.
switch q.type
    case 'line'
        xy = q.p;
    case 'circle'
        a = (0:3:360).';
        xy = q.p + q.r * [cosd(a), sind(a)];
    otherwise
        a = linspace(q.a0, q.a1, 1 + ceil((q.a1 - q.a0) / 3)).';
        xy = q.p + q.r * [cosd(a), sind(a)];
end
end
