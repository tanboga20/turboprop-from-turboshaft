function [B, must] = paintedPlaces(fig, H, img, about, picture)
%PAINTEDPLACES Where the window draws controls, found by their background.
%   [B, must] = paintedPlaces(fig, H, img, about, picture) gives, for each component of the cell
%   array H, its place [left top right bottom] in the image img of the figure fig: a second
%   image, picture(fig), is taken with a colour of its own behind each, and the place is
%   where, within its row [left top right bottom] of about, the two images differ by that
%   colour. The edge of a letter on another colour can have the same hue: a line of the
%   image counts when at least a third of the fullest one has the colour. The components get
%   their own background back. NaN for a component that shows no background (a table, a
%   panel, an HTML part, a button that is off) or that the window does not show; must: the
%   indices of those that show one, NaN only when the window does not show them.

COLORS = [1 0 1; 0 1 0; 0 1 1; 1 1 0; 1 0 0; 0 0 1];    % at most six in an image
B = NaN(numel(H), 4);
can = find(cellfun(@hasBackground, H));
must = can(cellfun(@(h) ~isprop(h, 'Enable') || strcmp(char(h.Enable), 'on'), H(can)));
for first = 1:size(COLORS, 1):numel(can)
    batch = can(first:min(end, first + size(COLORS, 1) - 1));
    undo = cell(1, numel(batch));
    for j = 1:numel(batch)
        undo{j} = paint(H{batch(j)}, COLORS(j, :));
    end
    img2 = double(picture(fig));
    clear undo                                      % each its own background again
    low = min(img2, [], 3);
    span = max(img2, [], 3) - low;                  % 0 for white, grey and black
    changed = max(abs(img2 - double(img)), [], 3) > 20 & span > 40;
    for j = 1:numel(batch)
        in = changed;
        for c = 1:3                                 % the colour, or a paler one of its hue
            in = in & abs((img2(:, :, c) - low) ./ max(span, 1) - COLORS(j, c)) < 0.15;
        end
        a = round(about(batch(j), :));
        outside = true(size(in));
        outside(max(1, a(2)):min(end, a(4)), max(1, a(1)):min(end, a(3))) = false;
        in(outside) = false;
        rows = find(sum(in, 2) >= max(5, max(sum(in, 2)) / 3));
        cols = find(sum(in, 1) >= max(5, max(sum(in, 1)) / 3));
        if ~isempty(rows) && ~isempty(cols)
            B(batch(j), :) = [cols(1) - 1, rows(1) - 1, cols(end) + 1, rows(end) + 1];
        end
    end
end
end

function tf = hasBackground(h)
kind = regexp(class(h), '\w+$', 'match', 'once');
tf = any(strcmp(kind, {'Label', 'Button', 'DropDown', 'EditField', 'NumericEditField', 'ListBox', ...
    'TextArea', 'Tree', 'TreeNode'}));
end

function undo = paint(h, color)
% The background of h in color; its own again when undo is cleared.
if isa(h, 'matlab.ui.container.TreeNode')
    tree = ancestor(h, 'uitree');
    chosen = tree.SelectedNodes;
    tree.SelectedNodes = [];                        % the colour of the chosen line covers it
    addStyle(tree, uistyle('BackgroundColor', color), 'node', h);
    undo = onCleanup(@() plainNode(tree, chosen));
else
    old = h.BackgroundColor;
    h.BackgroundColor = color;
    undo = onCleanup(@() set(h, 'BackgroundColor', old));
end
end

function plainNode(tree, chosen)
removeStyle(tree, height(tree.StyleConfigurations));    % the last one added
if ~isempty(chosen)
    tree.SelectedNodes = chosen;
end
end
