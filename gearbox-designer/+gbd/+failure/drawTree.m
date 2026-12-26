function drawTree(ax, T, lang)
%DRAWTREE The chain of causes as a picture.
%   gbd.failure.drawTree(ax, T, lang) draws T (gbd.failure.tree) in the axes ax: the event on top, the
%   ways to it below, each a column of the parts that can cause it. The words on each part say
%   whether it is enough alone, so the picture can be read without colours.
%   One unit of the axes is one pixel, so whoever changes the size of the axes draws it again. It
%   needs about 900 by 500 pixels.

GAP = 12;                              % [px] between the columns
ROWS = 7;                              % the most parts one below the other
BAR = [0.09 0.22 0.42];
LINE = 1.22;                           % a line of text, in heights of its letters
delete(ax.Children);
s = getpixelposition(ax);
s = max(round(s(3:4)), [420 260]);
[W, H] = deal(s(1), s(2));
set(ax, 'XLim', [0 W], 'YLim', [0 H], 'YDir', 'reverse', 'Visible', 'off');
hold(ax, 'on');
font = min(12, max(8, W / 85));
line = 1.25 * font;

% the columns: a way with more than ROWS parts gets two of them
tall = arrayfun(@(g) ceil(numel(g.items) / ROWS), T.groups);
wide = (W - GAP * (numel(tall) - 1) - 2) / sum(tall);
deep = ceil(arrayfun(@(g) numel(g.items), T.groups) ./ tall);      % the parts one below the other, by way
rows = max(deep);

% the event on top and the word for "one is enough"
top = [W / 2 - min(0.3 * W, 190), 2, 2 * min(0.3 * W, 190), 2.4 * line];
box(top, BAR, BAR, '-');
words(top, T.(['top_' lang]), 1.15 * font, 'w', 'bold');
bus = top(2) + top(4) + 1.9 * line;
stroke([W / 2, W / 2], [top(2) + top(4), bus]);
text(ax, W / 2 + 8, top(2) + top(4) + 0.9 * line, gbd.ui.str('failure_any', lang), 'FontUnits', 'pixels', 'FontSize', font, ...
    'Color', [0.3 0.35 0.4], 'Interpreter', 'none', 'VerticalAlignment', 'middle');

head = bus + 0.8 * line;
first = head + 3.1 * line;
legendY = H - 1.5 * line;
step = (legendY - 0.4 * line - first) / rows;
x = 1;
centres = zeros(1, numel(tall));
for g = 1:numel(T.groups)
    w = tall(g) * wide;
    centres(g) = x + w / 2;
    stroke(centres([g g]), [bus, head]);
    box([x, head, w, 2.6 * line], [0.88 0.92 0.97], BAR, '-');
    words([x, head, w, 2.6 * line], T.groups(g).(['name_' lang]), font, BAR, 'bold');
    part = T.groups(g).items;
    for k = 1:numel(part)
        c = floor((k - 1) / deep(g));
        one([x + c * wide + (c > 0) * 3, first + (k - 1 - c * deep(g)) * step, wide - (tall(g) > 1) * 3, step - 0.35 * line], part(k));
    end
    x = x + w + GAP;
end
stroke(centres([1 end]), [bus bus]);

% what the words on the parts mean
marks = {'single', 'shared', 'guard', 'action', 'outside'};
for k = 1:numel(marks)
    at = 1 + (k - 1) * W / numel(marks);
    rectangle(ax, 'Position', [at, legendY + 0.2 * line, 0.8 * font, 0.8 * font], 'FaceColor', colourOf(marks{k}), 'EdgeColor', 'none');
    text(ax, at + 1.3 * font, legendY + 0.2 * line + 0.4 * font, gbd.ui.str(['failure_legend_' marks{k}], lang), 'FontUnits', 'pixels', ...
        'FontSize', 0.92 * font, 'Color', [0.2 0.25 0.3], 'Interpreter', 'none', 'VerticalAlignment', 'middle');
end
hold(ax, 'off');

    function one(at, q)
        colour = colourOf(q.mark);
        style = '-';
        if strcmp(q.mark, 'outside')
            style = '--';
        end
        box(at, 'w', [0.65 0.7 0.76], style);
        rectangle(ax, 'Position', [at(1), at(2), 5, at(4)], 'FaceColor', colour, 'EdgeColor', 'none');
        name = q.(['name_' lang]);
        if q.order > 0
            name = sprintf('%d. %s', q.order, name);
        end
        note = q.(['note_' lang]);
        if isempty(note)
            note = gbd.ui.str(['failure_mark_' q.mark], lang);
        end
        room = at(3) - 14;
        a = folded(name, room, font);
        b = folded(note, room, 0.88 * font);
        most = max(1, floor(at(4) / (LINE * font)));
        b = b(1:min(end, max(0, most - numel(a))));
        y = at(2) + at(4) / 2;
        high = LINE * (numel(a) * font + numel(b) * 0.88 * font);
        text(ax, at(1) + 10, y - 0.5 * high, a, 'FontUnits', 'pixels', 'FontSize', font, 'Color', [0.1 0.13 0.18], ...
            'Interpreter', 'none', 'VerticalAlignment', 'top', 'Margin', 0.1, 'Tag', 'name');
        if ~isempty(b)
            text(ax, at(1) + 10, y - 0.5 * high + LINE * numel(a) * font, b, 'FontUnits', 'pixels', 'FontSize', 0.88 * font, ...
                'Color', 0.8 * colour, 'Interpreter', 'none', 'VerticalAlignment', 'top', 'Margin', 0.1, 'Tag', 'note');
        end
    end

    function box(at, face, edge, style)
        rectangle(ax, 'Position', at, 'FaceColor', face, 'EdgeColor', edge, 'LineStyle', style);
    end

    function stroke(px, py)
        plot(ax, px, py, '-', 'Color', [0.45 0.5 0.56], 'LineWidth', 1);
    end

    function words(at, s, size, colour, weight)
        text(ax, at(1) + at(3) / 2, at(2) + at(4) / 2, folded(s, at(3) - 10, size), 'FontUnits', 'pixels', 'FontSize', size, ...
            'Color', colour, 'FontWeight', weight, 'Interpreter', 'none', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');
    end
end

function c = colourOf(mark)
switch mark
    case 'single'
        c = [0.75 0.15 0.10];
    case 'shared'
        c = [0.13 0.38 0.68];
    case 'guard'
        c = [0.09 0.48 0.29];
    case 'action'
        c = [0.60 0.42 0.02];
    otherwise
        c = [0.45 0.50 0.56];
end
end

function c = folded(s, room, size)
% The lines of s that fit a width: a character takes 0.56 of its size on average.
most = max(6, floor(room / (0.56 * size)));
c = {};
now = '';
for w = strsplit(s, ' ')
    if isempty(now)
        now = w{1};
    elseif numel(now) + 1 + numel(w{1}) <= most
        now = [now ' ' w{1}]; %#ok<AGROW>
    else
        c{end + 1} = now; %#ok<AGROW>
        now = w{1};
    end
end
c{end + 1} = now;
end
