function [zones, rear] = zonesOf(b, step, t, alone)
%ZONESOF The outline of the housing along z, and its rear wall.
%   [zones, rear] = gbd.cad.plan.zonesOf(b, step, t, alone)
%
%   t: the thicknesses of the housing (gbd.cad.plan.thickness), its defaults when left out. b: the bearings of the
%   propeller shaft (gbd.cad.plan.bearingRow); step [mm]: the front face of the wall behind the front nose. zones are the rows [z0 z1 D] of
%   gbd.cad.plan.housingParts: the outline round the stages from the rear face z = 0 to step
%   (D NaN), then the nose (gbd.cad.plan.noseOf) up to the end of the last bearing. Where the
%   first bearing stands wholly behind the rear wall, a second nose reaches back to it.
%   rear is a function: rear(seats) gives the walls (gbd.cad.plan.wall) at the rear, with
%   the seats {xy, bearings} of the other shafts and that of b(1) where it stands there. alone
%   [false]: no other wall holds b(1), so it has its seat in the rear wall also where it stands
%   some way in front of it, in a boss that reaches to it.

if nargin < 3
    t = gbd.cad.plan.thickness();
end
if nargin < 4
    alone = false;
end
D = gbd.cad.plan.noseOf(b, t.nose);
ends = [b(1).z, b(1).z + b(1).B];          % the seat of the first bearing
if ~isempty(b(1).seat)
    ends = [b(1).seat.z0, b(1).seat.z1];
end
zones = [0, step, NaN; step, b(end).z + b(end).B, D];
if ends(2) <= 0
    zones = [ends(1), 0, D; zones];
    rear = @(seats) [gbd.cad.plan.wall('rear', 'nose', ends(1), {[0 0], b(1)}), ...
        gbd.cad.plan.wall('rear', 'rear', t.rear / 2, seats, [0 0 D - 2 * t.nose])];
elseif b(1).z < step - t.front - 1e-6 && (alone || b(1).z < t.rear)
    rear = @(seats) gbd.cad.plan.wall('rear', 'rear', 0, [seats; {[0 0], b(1)}]);
else
    rear = @(seats) gbd.cad.plan.wall('rear', 'rear', 0, seats);
end
end
