function L = tornLine(z, y)
%TORNLINE Where a partial section is broken off: rows [z1 y1 z2 y2] of a line at the height y from
%   z(1) to z(2) with a kink in its middle, a little longer than the view [mm of the part].

over = 0.04 * (z(2) - z(1)) + 2;
w = min(6, 0.1 * (z(2) - z(1)));
m = mean(z);
p = [z(1) - over, y; m - w, y; m - 0.4 * w, y + 1.4 * w; m + 0.4 * w, y - 1.4 * w; m + w, y; z(2) + over, y];
L = [p(1:end - 1, :), p(2:end, :)];
end
