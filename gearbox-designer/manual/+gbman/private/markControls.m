function [img, at] = markControls(img, B, scale)
%MARKCONTROLS The numbers 1, 2, 3, ... on controls in a screenshot.
%   [img, at] = markControls(img, B, scale) draws on the RGB image img, for each row
%   [left top right bottom] of B (pixels of img), a thin frame around the control and, at
%   its edge, a disc with the number of the row; at holds the centre [x y] of each disc.
%   scale is the pixels of img per pixel of the window.
%   A disc stands at the left of its control, unless it would cover text or another disc
%   there: then at the place at the edge of the control where it covers the least.

COLOR = [201 62 10];
R = round(12 * scale);                              % radius of a disc
FREE = round(4 * scale);                            % kept free around it, too
[high, wide, ~] = size(img);
ink = zeros(high + 2 * FREE, wide + 2 * FREE);
ink(FREE + (1:high), FREE + (1:wide)) = strokes(img);
[x, y] = meshgrid(-R - FREE:R + FREE);
in = hypot(x, y) <= R + FREE;
at = zeros(size(B, 1), 2);
for k = 1:size(B, 1)
    b = B(k, :);
    mid = min((b(2) + b(4)) / 2, b(2) + 1.5 * R);   % near the top of a large control
    [over, out] = deal(R - round(5 * scale), R + FREE);
    places = [b(1) - out, mid                       % beside it, at its right end, on its edge
        b(3) - out, mid
        b(3) + out, mid
        b(1) + R, b(4) + over
        b(3) - R, b(4) + over
        b(1) + R, b(2) - over
        b(3) - R, b(2) - over];
    if b(3) - b(1) < 6 * R                          % no room within a small one
        places(2, :) = [];
    end
    cost = Inf(size(places, 1), 1);
    for p = 1:numel(cost)
        c = round(places(p, :));
        others = hypot(at(1:k - 1, 1) - c(1), at(1:k - 1, 2) - c(2));
        if any(c <= R + 1) || c(1) >= wide - R || c(2) >= high - R || any(others < 2 * R + 2)
            continue
        end
        cost(p) = sum(ink(sub2ind(size(ink), c(2) + FREE + y(in), c(1) + FREE + x(in)))) + 2 * p;
    end
    [~, p] = min(cost);
    at(k, :) = round(places(p, :));
end
for k = 1:size(B, 1)                                % the frames, then the discs over them
    img = frame(img, round(B(k, :)) + [-3 -3 3 3], COLOR);
end
for k = 1:size(B, 1)
    [disc, alpha] = numberDisc(k, R, COLOR);
    n = (size(alpha, 1) - 1) / 2;
    rows = at(k, 2) - n:at(k, 2) + n;
    cols = at(k, 1) - n:at(k, 1) + n;
    in = rows >= 1 & rows <= high;
    jn = cols >= 1 & cols <= wide;
    part = double(img(rows(in), cols(jn), :));
    a = alpha(in, jn);
    img(rows(in), cols(jn), :) = uint8(part .* (1 - a) + disc(in, jn, :) .* a);
end
end

function ink = strokes(img)
% Where the image changes sharply: 1 for letters, 0.1 for the long lines of borders and grids.
LONG = 31;                                          % pixels
g = mean(double(img), 3);
across = [abs(diff(g, 1, 2)) > 40, false(size(g, 1), 1)];
down = [abs(diff(g, 1, 1)) > 40; false(1, size(g, 2))];
isLine = @(a, dim) movmax(double(movsum(double(a), LONG, dim) == LONG), LONG, dim) > 0;
letters = (across & ~isLine(across, 1)) | (down & ~isLine(down, 2));
ink = max(double(letters), 0.1 * (across | down));
end

function img = frame(img, b, color)
% A frame two pixels wide along b, cut at the edges of the image.
[high, wide, ~] = size(img);
line = false(high, wide);
box = @(d) deal(max(1, b(2) + d):min(high, b(4) - d), max(1, b(1) + d):min(wide, b(3) - d));
[r, c] = box(0);
line(r, c) = true;
[r, c] = box(2);
line(r, c) = false;
for k = 1:3
    p = img(:, :, k);
    p(line) = color(k);
    img(:, :, k) = p;
end
end

function [disc, alpha] = numberDisc(n, R, color)
% A disc of radius R with the number n in white and a white rim, and its opacity, drawn
% eight times larger and averaged down.
persistent kept
key = sprintf('n%d_%d', n, R);
if isfield(kept, key)
    [disc, alpha] = deal(kept.(key){:});
    return
end
UP = 8;
side = 2 * (R + 2) + 1;                             % pixels
fig = figure('Visible', 'off', 'Color', 'k', 'Units', 'pixels', 'Position', [50 50 400 400], ...
    'InvertHardcopy', 'off', 'HandleVisibility', 'off');
closer = onCleanup(@() close(fig));
ax = axes(fig, 'Position', [0 0 1 1], 'Visible', 'off', 'XLim', [0 1], 'YLim', [0 1]);
text(ax, 0.5, 0.5, sprintf('%d', n), 'Color', 'w', 'FontName', 'Arial', 'FontWeight', 'bold', ...
    'FontUnits', 'normalized', 'FontSize', 1.25 * R / side, 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'middle');
glyph = mean(double(print(fig, '-RGBImage', '-r96')), 3) / 255;
[x, y] = meshgrid(((1:side * UP) - 0.5) / UP - side / 2);
glyph = interp2(linspace(-side / 2, side / 2, size(glyph, 2)), linspace(-side / 2, side / 2, size(glyph, 1)), glyph, x, y);
glyph(isnan(glyph)) = 0;
glyph = centred(glyph);
r = hypot(x, y);
white = max(glyph, double(r > R));
small = @(a) squeeze(mean(mean(reshape(a, UP, side, UP, side), 1), 3));
alpha = small(double(r <= R + 1.5));
disc = zeros(side, side, 3);
for k = 1:3
    disc(:, :, k) = small(white * 255 + (1 - white) * color(k));
end
kept.(key) = {disc, alpha};
end

function g = centred(g)
% The glyph moved so that its ink stands in the middle.
[r, c] = find(g > 0.5);
if ~isempty(r)
    g = circshift(g, round([size(g, 1) + 1 - min(r) - max(r), size(g, 2) + 1 - min(c) - max(c)] / 2));
end
end
