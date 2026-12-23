function [img, scale, B] = pictureWith(fig, H)
%PICTUREWITH A window as an image, with the place of controls in it.
%   [img, scale, B] = pictureWith(fig, H) is the figure fig as an RGB image, scale its
%   pixels per pixel of the window, and for each component of the cell array H, an entry of
%   the menu too, the place it has in the image, a row [left top right bottom] of B: what of
%   it the page shows. A page that scrolls stands at its top; when that does not show all of
%   its controls in H, it is scrolled so that it does, with as much under them as there is
%   room for.
%   The place is the one the window draws the component at (paintedPlaces), as the position
%   MATLAB gives is up to 20 pixels off on a page with a scroll bar at its lower edge. A
%   component without a background of its own (a table, an HTML part, a panel) stands at the
%   position MATLAB gives, moved onto the border the image shows.
%   Errors: gbman:callout when the controls cannot be seen together; gbman:screen when the
%   window does not fit the screen, which cuts the picture.

G = findall(fig, 'Type', 'uigridlayout', 'Scrollable', 'on');
G = reshape(G(arrayfun(@isShown, G)), 1, []);
for g = G
    scroll(g, 'top');
end
isEntry = cellfun(@(h) isa(h, 'matlab.ui.container.TreeNode'), H);
for k = find(isEntry)
    scroll(ancestor(H{k}, 'uitree'), H{k});
end
img = picture(fig);                                 % the positions hold once it is drawn
window = fig.Position(3:4);
scale = [size(img, 2), size(img, 1)] ./ window;
if abs(diff(scale)) > 0.01 || scale(1) < 0.99
    error('gbman:screen', 'The picture is %d x %d pixels, the window %d x %d: the screen is too small for it.', ...
        size(img, 2), size(img, 1), window);
end
scale = scale(1);
B = zeros(numel(H), 4);                             % [x y w h] from the lower left corner
for k = find(~isEntry)
    B(k, :) = getpixelposition(H{k}, true);
end
for g = G
    mine = cellfun(@(h) isInside(h, g), H);
    if ~any(mine)
        continue
    end
    view = getpixelposition(g, true);
    top = B(mine, 2) + B(mine, 4);
    low = top - min(B(mine, 4), view(4) / 2);       % of a very high control its upper part
    if min(low) < view(2)
        % the row of the grid to stand at its lower edge: the lowest one that leaves the
        % highest control in view
        rows = g.Children;
        while isscalar(rows) && isa(rows, 'matlab.ui.container.GridLayout')
            rows = rows.Children;                   % a grid inside the one that scrolls
        end
        y = arrayfun(@lowerEdge, rows);
        ok = y <= min(low) & y >= max(top) - view(4);
        if ~any(ok)
            error('gbman:callout', 'The callouts of a page are too far apart to be seen together.');
        end
        y(~ok) = Inf;
        [y, k] = min(y);
        scroll(g, rows(k));
        img = picture(fig);
        top = top + lowerEdge(rows(k)) - y;
    end
    low = max(top - B(mine, 4), view(2));           % what of it the grid shows
    B(mine, [2 4]) = [low, top - low];
end
B = [B(:, 1) - 1, window(2) - B(:, 2) - B(:, 4) + 1, B(:, 1) + B(:, 3) - 1, window(2) - B(:, 2) + 1] * scale;
about = B + [-1 -1 1 1] * round(40 * scale);        % where to look for each: MATLAB's position
about(isEntry, :) = repmat([1 1 size(img, 2) size(img, 1)], nnz(isEntry), 1);
painted = paintedPlaces(fig, H, img, about, @picture);
for k = 1:numel(H)
    if ~any(isnan(painted(k, :)))
        B(k, :) = painted(k, :);
    elseif isEntry(k) || any(B(k, 1:2) < -2) || B(k, 3) > size(img, 2) + 2 || B(k, 4) > size(img, 1) + 2
        error('gbman:callout', 'A callout stands outside the window (%s).', class(H{k}));
    else
        B(k, :) = ontoBorder(img, B(k, :), H{k}, scale);
    end
end
end

function img = picture(fig)
% The window as an RGB image. A drawing with two vertical axes comes without the curve of
% the first one until its limits are set once the window has been drawn: it is taken twice.
file = [tempname '.png'];
cleaner = onCleanup(@() delete(file));
ax = findall(fig, 'Type', 'axes');
ax = ax(arrayfun(@(a) isShown(a) && numel(a.YAxis) == 2, ax));
for k = 1:1 + ~isempty(ax)
    for a = reshape(ax, 1, [])
        for side = reshape(a.YAxis, 1, [])
            side.Limits = side.Limits;
        end
    end
    drawnow;
    pause(1);                                       % the HTML parts draw in their own time
    exportapp(fig, file);
end
img = imread(file);
end

function y = lowerEdge(h)
p = getpixelposition(h, true);
y = p(2);
end

function tf = isInside(h, g)
tf = false;
while ~isempty(h) && ~tf
    tf = isequal(h, g);
    h = h.Parent;
end
end

function b = ontoBorder(img, b, h, scale)
% The place b of a control with a border, moved up or down onto the border the image shows.
kind = regexp(class(h), '\w+$', 'match', 'once');
if ~any(strcmp(kind, {'Button', 'Table'}))
    return
end
[high, wide, ~] = size(img);
cols = max(1, round(b(1) + 4 * scale)):min(wide, round(b(3) - 4 * scale));
change = [0; mean(abs(diff(mean(double(img(:, cols, :)), 3))), 2); 0];  % of row r from row r - 1
reach = round(6 * scale);
moves = -reach:reach;
top = min(max(round(b(2)) + moves, 1), high + 1);
low = min(max(round(b(4)) + moves + 1, 1), high + 1);
score = change(top) + change(low);
[best, k] = max(score);
if best > 10 && best > 1.2 * score(reach + 1)
    b = b + [0 1 0 1] * moves(k);
end
end
