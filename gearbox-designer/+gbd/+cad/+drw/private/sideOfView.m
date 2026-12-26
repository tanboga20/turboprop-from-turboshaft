function s = sideOfView(from)
%SIDEOFVIEW Where the view from an end stands beside the section, in first angle projection:
%   seen from +Z (from 1) on its left, from -Z on its right.

sides = {'right', 'left'};
s = sides{1 + (from > 0)};
end

