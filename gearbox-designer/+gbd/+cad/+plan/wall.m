function w = wall(part, name, z, seats, passes, ring, hold)
%WALL A wall of the housing, as gbd.cad.plan.housingParts takes it.
%   w = gbd.cad.plan.wall(part, name, z, seats)
%   w = gbd.cad.plan.wall(part, name, z, seats, passes, ring, hold)
%
%   part: 'rear', 'mid' or 'front', the part of the housing it belongs to. name: 'rear', 'nose'
%   (the end of a nose behind the rear wall), 'stage' (between two stages), 'ring' (holds a
%   ring gear), 'inner' (behind the front nose) or 'front'. z [mm]: the outer face of an end
%   wall, the middle plane of an inner one and of the plate. seats: a cell with the rows
%   {xy, b}, the bearings b (gbd.cad.plan.bearingRow) on the axis xy, or the rows
%   [x y D B z0] themselves. passes: rows [x y d], [] for none. ring [false]: the seat holds a
%   ring gear, hold [[]]: with the pins, the lip and the groove of gbd.cad.plan.ringHold.

if nargin < 5 || isempty(passes)
    passes = zeros(0, 3);
end
if nargin < 6
    ring = false;
end
if nargin < 7
    hold = [];
end
if iscell(seats)
    rows = zeros(0, 5);
    for k = 1:size(seats, 1)
        b = seats{k, 2};
        rows = [rows; repmat(seats{k, 1}, numel(b), 1), [[b.D]; [b.B]; [b.z]].']; %#ok<AGROW>
    end
    seats = rows;
end
w = struct('part', part, 'name', name, 'z', z, 'seats', seats, 'passes', passes, 'ring', ring, 'hold', {hold});
end
