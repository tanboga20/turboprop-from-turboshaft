function [img, scale, B] = pictureWith(fig, H, names, answer)
%PICTUREWITH A window as an image, with the place of controls in it.
%   [img, scale, B] = pictureWith(fig, H, names, answer) is the figure fig as an RGB image, scale its
%   pixels per pixel of the window, and for each component of the cell array H, an entry of
%   the menu too, the place it has in the image, a row [left top right bottom] of B: what of
%   it the page shows. A page that scrolls stands at its top; when that does not show all of
%   its controls in H, it is scrolled so that it does, with as much under them as there is
%   room for. names, the words of the controls, stand in the errors.
%   A page that has just been calculated scrolls late, and MATLAB can give positions the
%   window does not have. So the picture counts only when the positions are the same before
%   and after it and stand where they should, and when the window draws there the controls in
%   H and one more of each page that scrolls (witnessOf), as their colours tell. Else the page
%   is asked again, every few pictures scrolled away and back, for at most PATIENCE seconds.
%   The place is the one the window draws the component at (paintedPlaces), as the position
%   MATLAB gives is up to 20 pixels off on a page with a scroll bar at its lower edge. A
%   component without a background of its own (a table, an HTML part, a panel) stands at the
%   position MATLAB gives, moved onto the border the image shows.
%   MATLAB waits for the answer of a window without a limit (exportapp); a page that hangs
%   never gives one. So a window that needs more than answer seconds for a
%   picture is closed, which ends the wait: the error gbman:late.
%   Errors: gbman:late, the window closed; gbman:callout when the controls cannot be seen together or the window does not
%   show them where MATLAB says they are, with the positions; gbman:screen when the window does not fit the screen, which
%   cuts the picture.

PATIENCE = 90;
LOOKS = 4;                                          % pictures before a page is scrolled once more
G = findall(fig, 'Type', 'uigridlayout', 'Scrollable', 'on');
G = reshape(G(arrayfun(@(g) isShown(g) && isOnTab(g), G)), 1, []);
isEntry = false(1, numel(H));
inside = false(numel(G), numel(H));                 % the grid that scrolls a control
for k = 1:numel(H)
    isEntry(k) = isa(H{k}, 'matlab.ui.container.TreeNode');
    for i = 1:numel(G)
        inside(i, k) = ~isEntry(k) && isInside(H{k}, G(i));
    end
end
target = cell(1, numel(G));                         % the row a page is scrolled to; [] its top
arrayfun(@(g) scroll(g, 'top'), G);
[look, since] = deal(0);                            % since: pictures since a page was scrolled
unseen = '';                                        % the controls that the last picture did not show
clock = tic;
picture = @(varargin) pictureOf(answer, varargin{:});
while true
    late = look > 0 && toc(clock) > PATIENCE;
    [look, since] = deal(look + 1, since + 1);
    for k = find(isEntry)
        scroll(ancestor(H{k}, 'uitree'), H{k});
    end
    [img, held] = picture(fig, @() placesOf(H, isEntry));
    window = fig.Position(3:4);
    scale = [size(img, 2), size(img, 1)] ./ window;
    if abs(diff(scale)) > 0.01 || scale(1) < 0.99
        error('gbman:screen', 'The picture is %d x %d pixels, the window %d x %d: the screen is too small for it.', ...
            size(img, 2), size(img, 1), window);
    end
    scale = scale(1);
    P = placesOf(H, isEntry);
    ready = held;
    for i = 1:numel(G) * held                       % moving still: another look, no new request
        if ~any(inside(i, :))
            ready = ready && (G(i).ScrollableViewportLocation(2) > 0 || look > 2 * LOOKS);
            continue
        end
        [state, row] = pageState(G(i), P(inside(i, :), :), target{i});
        ready = ready && strcmp(state, 'holds');
        if strcmp(state, 'further')                 % from its top on to the row
            [target{i}, since] = deal(row, 0);
            scroll(G(i), row);
        end
    end
    if ready
        [B, unseen] = inImage(fig, H, names, isEntry, inside, G, P, img, scale, picture);
        if isempty(unseen) && all(isWithin(B, img)) && isequal(P, placesOf(H, isEntry))
            break
        end
    end
    if late
        error('gbman:callout', '%s', whereAll(names, H, G, inside, placesOf(H, isEntry), window, look, toc(clock), unseen));
    elseif since >= LOOKS                           % away and back, as a page that MATLAB takes
        since = 0;                                  % to stand there already does not move
        target = cell(1, numel(G));
        arrayfun(@(g) scroll(g, 'bottom'), G);
        drawnow;
        pause(0.5);
        arrayfun(@(g) scroll(g, 'top'), G);
    end
end
for k = find(B(:, 5)' == 0)                         % those not found by their colour
    B(k, 1:4) = ontoBorder(img, B(k, 1:4), H{k}, scale);
end
B = B(:, 1:4);
end

function B = placesOf(H, isEntry)
% The places [x y w h] MATLAB gives, from the lower left corner of the window; zeros for an
% entry of the menu, which has none.
B = zeros(numel(H), 4);
for k = find(~isEntry)
    B(k, :) = getpixelposition(H{k}, true);
end
end

function [state, row] = pageState(g, B, target)
% Where the page g stands: 'holds', at its top or at the row target with all of its controls
% (places B) in view; 'further', at its top, and row has to come to its lower edge; 'moves',
% somewhere else.
NEAR = 24;                                          % MATLAB's position is up to 20 pixels off
row = [];
view = getpixelposition(g, true);
rows = g.Children;
while isscalar(rows) && isa(rows, 'matlab.ui.container.GridLayout')
    rows = rows.Children;                           % a grid inside the one that scrolls
end
rows = rows(arrayfun(@isShown, rows));              % there is one: a callout stands in it
R = cell2mat(arrayfun(@(h) getpixelposition(h, true), reshape(rows, [], 1), 'UniformOutput', false));
top = B(:, 2) + B(:, 4);
low = top - min(B(:, 4), view(4) / 2);              % of a very high control its upper part
if ~isempty(target)
    state = 'moves';
    if min(low) >= view(2) - NEAR && max(top) <= view(2) + view(4) + NEAR
        state = 'holds';
    end
    return
end
gap = view(2) + view(4) - max(R(:, 2) + R(:, 4));   % over the first row: the padding
state = 'moves';
if gap > -3 && gap < 60
    state = 'holds';
end
if strcmp(state, 'moves') || isempty(low) || min(low) >= view(2)
    return
end
% the row to stand at the lower edge: the lowest one that leaves the highest control in view
y = R(:, 2);
ok = y <= min(low) & y >= max(top) - view(4);
if ~any(ok)
    error('gbman:callout', 'The callouts of a page are too far apart to be seen together.');
end
y(~ok) = Inf;
[~, k] = min(y);
[state, row] = deal('further', rows(k));
end

function [B, unseen] = inImage(fig, H, names, isEntry, inside, G, B, img, scale, picture)
% The places B of the window as places [left top right bottom] of the image; a fifth column
% is 1 for those found by their colour, else 0. unseen names those that should show one there
% and do not, the witnesses of the pages too.
high = fig.Position(4);
n = numel(H);
for i = 1:numel(G)
    [h, p] = witnessOf(G(i), H);
    if ~isempty(h)
        [H{end + 1}, B(end + 1, :), names{end + 1}] = deal(h, p, sprintf('"%s"', strjoin(cellstr(h.Text)))); %#ok<AGROW>
        inside(:, end + 1) = false; %#ok<AGROW>     % in view as it is
        isEntry(end + 1) = false; %#ok<AGROW>
    end
end
for i = 1:size(inside, 1)
    mine = inside(i, :);
    view = getpixelposition(G(i), true);
    top = B(mine, 2) + B(mine, 4);
    low = max(top - B(mine, 4), view(2));           % what of it the page shows
    B(mine, [2 4]) = [low, top - low];
end
B = [B(:, 1) - 1, high - B(:, 2) - B(:, 4) + 1, B(:, 1) + B(:, 3) - 1, high - B(:, 2) + 1] * scale;
about = B + [-1 -1 1 1] * round(40 * scale);        % where to look for each: MATLAB's position
about(isEntry, :) = repmat([1 1 size(img, 2) size(img, 1)], nnz(isEntry), 1);
[found, must] = paintedPlaces(fig, H, img, about, picture);
hit = ~any(isnan(found), 2);
B(isEntry, :) = NaN;                                % an entry has no other place
B(hit, :) = found(hit, :);
B(:, 5) = hit;
unseen = strjoin(names(must(~hit(must))), ', ');
B = B(1:n, :);
end

function [h, p] = witnessOf(g, H)
% A label or a button that the page g shows whole where MATLAB says it stands, the highest
% one, and its place [x y w h]: whether the window draws it there tells whether the page
% stands there. Empty for a page without one, or when one of the controls H tells as much.
[h, p] = deal([]);
view = getpixelposition(g, true);
L = [findall(g, 'Type', 'uilabel'); findall(g, 'Type', 'uibutton')];
top = -Inf;
for k = 1:numel(L)
    if ~isShown(L(k)) || ~isOnTab(L(k)) || ~strcmp(char(L(k).Enable), 'on') || isempty(strjoin(cellstr(L(k).Text))) ...
            || ~isequal(scrolledBy(L(k)), g)
        continue
    end
    q = getpixelposition(L(k), true);
    if q(3) < 30 || q(4) < 12 || q(2) < view(2) || q(2) + q(4) > view(2) + view(4) || q(2) + q(4) <= top
        continue
    end
    [h, p, top] = deal(L(k), q, q(2) + q(4));
end
if ~isempty(h) && any(cellfun(@(c) isequal(c, h), H))
    [h, p] = deal([]);                              % it is looked for as a callout
end
end

function g = scrolledBy(h)
% The innermost grid around h that scrolls.
g = h.Parent;
while ~isempty(g) && ~(isa(g, 'matlab.ui.container.GridLayout') && strcmp(char(g.Scrollable), 'on'))
    g = g.Parent;
end
end

function tf = isWithin(B, img)
% Whether the places lie in the image; NaN, an entry that was not found, does not.
tf = all(B(:, 1:2) >= -2, 2) & B(:, 3) <= size(img, 2) + 2 & B(:, 4) <= size(img, 1) + 2;
end

function s = whereAll(names, H, G, inside, B, window, looks, seconds, unseen)
% What a page answered that did not show its controls: the place [x y w h] of each and of its
% page, from the lower left corner of the window.
s = sprintf('A callout stands outside the window: after %d pictures in %.0f s, its %d x %d pixels do not show all of them.', ...
    looks, seconds, window);
if ~isempty(unseen)
    s = sprintf('%s Not drawn where MATLAB says: %s.', s, unseen);
end
for k = 1:numel(H)
    s = sprintf('%s %s (%s) at [%s]', s, names{k}, class(H{k}), sprintf('%.0f ', B(k, :)));
    for i = find(inside(:, k))'
        s = sprintf('%s, page at [%s] scrolled to [%s]', s, sprintf('%.0f ', getpixelposition(G(i), true)), ...
            sprintf('%.0f ', G(i).ScrollableViewportLocation));
    end
    s = [s '.']; %#ok<AGROW>
end
s = strrep(s, ' ]', ']');
end

function [img, held] = pictureOf(answer, fig, places)
% The window as an RGB image; held: places() gave the same before it and after it. A drawing
% with two vertical axes comes without the curve of the first one until its limits are set
% once the window has been drawn: it is taken twice. A window that has not answered after
% answer seconds is closed: the error gbman:late.
file = [tempname '.png'];
cleaner = onCleanup(@() remove(file));
ax = findall(fig, 'Type', 'axes');
ax = ax(arrayfun(@(a) isShown(a) && numel(a.YAxis) == 2, ax));
for k = 1:1 + ~isempty(ax)
    for a = reshape(ax, 1, [])
        for side = reshape(a.YAxis, 1, [])
            side.Limits = side.Limits;
        end
    end
    rest = closesAfter(answer, @() fig); %#ok<NASGU>
    drawnow;
    pause(1);                                       % the HTML parts draw in their own time
    try
        if nargin > 2
            before = places();
        end
        exportapp(fig, file);
    catch err
        if isvalid(fig)
            rethrow(err);
        end
    end
    clear rest
    if ~isvalid(fig)
        error('gbman:late', 'The window gave no picture in %g seconds and was closed.', answer);
    end
end
img = imread(file);
held = nargin < 3 || isequal(before, places());
end

function remove(file)
if isfile(file)
    delete(file);
end
end

function tf = isOnTab(h)
% Whether the tabs around h, if any, are the chosen ones.
tf = true;
while tf && ~isempty(h.Parent)
    tf = ~isa(h, 'matlab.ui.container.Tab') || isequal(h.Parent.SelectedTab, h);
    h = h.Parent;
end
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
