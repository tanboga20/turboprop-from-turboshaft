function [Z, taken] = boltRoom(V, used)
%BOLTROOM The room at the bolts of the housing that metal has to leave free.
%   Z = boltRoom(V, used): rows [x y z0 z1 R], upright cylinders: the holes in the flanges and the room of
%   the socket at the ends of the bolts that still need it. V: the room of the parts (private/bodies),
%   used: rows [x1 y1 z1 x2 y2 z2 R] of the metal that stands already.
%
%   A bolt is turned with a socket at one end, while a spanner holds its other end. So one of its ends
%   keeps the room of the socket: where metal stands in its way at one end, the other end stays free.
%   The seats of washer, head and nut themselves are V.washers (private/seatsFree).
%
%   [Z, taken] = ...: taken has a row for each bolt, whether metal of used stands in the way of the socket
%   at the rear face of the flange (lower z) and at the front one.

Z = V.bolts;
taken = false(0, 2);
t = V.tools;
if isempty(t)
    return
end
n = size(t.xy, 1);
room = @(side) [t.xy, repmat([sort(t.z(side) + [0, 2 * side - 3] * t.far(side)), t.R], n, 1)];
far = {room(1), room(2)};
taken = false(n, 2);
near = max(used(:, 3), used(:, 6)) + used(:, 7) > t.z(1) - t.far(1) & min(used(:, 3), used(:, 6)) - used(:, 7) < t.z(2) + t.far(2);
for q = used(near, :).'
    for side = 1:2
        taken(:, side) = taken(:, side) | bodyGap(q(1:3).', q(4:6).', q(7), far{side}) < -1e-6;
    end
end
Z = [Z; far{1}(taken(:, 2) & ~taken(:, 1), :); far{2}(taken(:, 1) & ~taken(:, 2), :)];
end
