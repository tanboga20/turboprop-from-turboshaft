function [edges, cells] = axialCut(S, cutOnly)
%AXIALCUT The section of a solid along its axis, with the edges seen behind the cut.
%   [edges, cells] = axialCut(S): S of solidOf, cut at x = 0 and seen towards +x. Rows of
%   edges are lines [z1 y1 z2 y2] [mm], of cells the cut faces [z0 y0 z1 y1]. With cutOnly true
%   the edges are those of the cut faces alone.
%
%   Between two neighbouring heights of the features the solid does not change, so the
%   section is a grid of rectangles; in each the distance to the first surface behind the cut
%   is found on the line of sight (0 in the material that is cut). An edge stands where the
%   distance jumps.

NEAR = 1e-5;                               % mm beside an edge
JUMP = 0.2;                                % mm, a smaller step behind the cut is no edge
z = uniquetol(sort([S.z0, S.z1]), 1e-9);
y = [];
for s = S                                  % where outlines end and where the cut goes through them
    if ~isempty(s.rings)
        y = [y; s.rings(:); -s.rings(:)]; %#ok<AGROW>
    elseif ~isempty(s.discs)
        w = sqrt(max(s.discs(:, 3).^2 / 4 - s.discs(:, 1).^2, 0));
        y = [y; reshape(s.discs(:, 2) + [s.discs(:, 3) / 2, w] * [1 -1 0 0; 0 0 1 -1], [], 1)]; %#ok<AGROW>
    else
        y = [y; extremesOf(s.path); crossedAt(s)]; %#ok<AGROW>
    end
end
y = uniquetol(sort(y), 1e-7, 'DataScale', 1);
n = numel(y);
share = [0.5 0.2 0.8];                     % where the rows between two heights are looked at
at = [reshape(y(1:n - 1) + diff(y) * share, [], 1); y - NEAR; y + NEAR];
depth = inf(numel(at), numel(z) + 1);      % a column per height, one more on each side
for k = 1:numel(z) - 1
    depth(:, k + 1) = depthAt(S, (z(k) + z(k + 1)) / 2, at);
end
differ = @(a, b) (a == 0) ~= (b == 0) | isinf(a) ~= isinf(b) | abs(a - b) > JUMP;
if nargin > 1 && cutOnly
    differ = @(a, b) (a == 0) ~= (b == 0);
end
rows = numel(share) * (n - 1);
middle = reshape(depth(1:rows, :), n - 1, numel(share), []);
edges = zeros(0, 4);
for k = 1:numel(z)
    on = any(differ(middle(:, :, k), middle(:, :, k + 1)), 2);
    for run = runsOf(on).'
        edges(end + 1, :) = [z(k), y(run(1)), z(k), y(run(2) + 1)]; %#ok<AGROW>
    end
end
[low, high] = deal(depth(rows + (1:n), 2:end - 1), depth(rows + n + (1:n), 2:end - 1));
for i = 1:n
    on = differ(low(i, :), high(i, :)).';
    for run = runsOf(on).'
        edges(end + 1, :) = [z(run(1)), y(i), z(run(2) + 1), y(i)]; %#ok<AGROW>
    end
end
cells = zeros(0, 4);
for k = 1:numel(z) - 1
    for run = runsOf(middle(:, 1, k + 1) == 0).'
        cells(end + 1, :) = [z(k), y(run(1)), z(k + 1), y(run(2) + 1)]; %#ok<AGROW>
    end
end
end

function d = depthAt(S, z, y)
% The distance from x = 0 to the first material towards +x, Inf without any.
S = S([S.z0] < z & [S.z1] > z);
n = numel(S);
[lo, hi] = deal(cell(1, n));
for k = 1:n
    [lo{k}, hi{k}] = spansAt(S(k), y);
end
x = [zeros(numel(y), 1), lo{:}, hi{:}];
x(~(x >= 0)) = Inf;
x = sort(x, 2);
m = (x(:, 1:end - 1) + x(:, 2:end)) / 2;
in = false(size(m));
for k = 1:n
    here = false(size(m));
    for j = 1:size(lo{k}, 2)
        here = here | m > lo{k}(:, j) & m < hi{k}(:, j);
    end
    if S(k).add
        in = in | here;
    else
        in = in & ~here;
    end
end
in = in & diff(x, 1, 2) > 1e-9;
d = inf(numel(y), 1);
[any1, first] = max(in, [], 2);
rows = find(any1);
d(rows) = x(sub2ind(size(x), rows, first(rows)));
end

function y = crossedAt(s)
% The heights at which the plane x = 0 goes through the path of a step.
for k = 1:numel(s.path)                    % x and y changed over: the line y = 0
    s.path(k).p = fliplr(s.path(k).p);
    if strcmp(s.path(k).type, 'arc')
        s.path(k).c = fliplr(reshape(s.path(k).c, 1, []));
        s.path(k).ccw = ~s.path(k).ccw;
    end
end
[lo, hi] = spansAt(s, 0);
y = [lo; hi];
y = y(~isnan(y));
end

function y = extremesOf(path)
% The heights of the corners of a path and of the tops and bottoms of its arcs.
y = zeros(0, 1);
for e = reshape(path, 1, [])
    y = [y; e.p(:, 2)]; %#ok<AGROW>
    if strcmp(e.type, 'arc')
        v = e.p - e.c;
        r = hypot(v(1, 1), v(1, 2));
        a = atan2(v(:, 2), v(:, 1));
        if ~e.ccw
            a = flipud(a);
        end
        sweep = mod(a(2) - a(1), 2 * pi);
        for q = [pi / 2, -pi / 2]
            if sweep < 1e-9 || mod(q - a(1), 2 * pi) <= sweep
                y(end + 1, 1) = e.c(2) + r * sin(q); %#ok<AGROW>
            end
        end
    end
end
end
