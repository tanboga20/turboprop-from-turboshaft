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
%   [x y D B z0] themselves. Bearings in a liner have one seat, that of the liner. passes: rows
%   [x y d], [] for none. ring [false]: the seat holds a ring gear, hold [[]]: with the pins, the
%   lip and the groove of gbd.cad.plan.ringHold. The field holds of w is a struct array with what
%   keeps the liners of these seats from sliding, xy its axis (gbd.cad.plan.linerHold).

if nargin < 5 || isempty(passes)
    passes = zeros(0, 3);
end
if nargin < 6
    ring = false;
end
if nargin < 7
    hold = [];
end
holds = [];
if iscell(seats)
    rows = zeros(0, 5);
    for k = 1:size(seats, 1)
        b = seats{k, 2};
        own = [[b.D]; [b.B]; [b.z]].';
        if ~isempty(b(1).seat)
            q = [b.seat];
            [~, first] = unique([q.no]);
            q = q(first);
            own = [[q.D_out]; [q.z1] - [q.z0]; [q.z0]].';
            for i = 1:size(seats{k, 1}, 1)
                for h = [q.hold]
                    h.xy = seats{k, 1}(i, :);
                    holds = [holds, h]; %#ok<AGROW>
                end
            end
        end
        rows = [rows; repmat(seats{k, 1}, size(own, 1), 1), own]; %#ok<AGROW>
    end
    seats = rows;
end
w = struct('part', part, 'name', name, 'z', z, 'seats', seats, 'passes', passes, 'ring', ring, 'hold', {hold}, 'holds', {holds});
end
