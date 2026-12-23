function [zones, rear] = zonesOf(b, step)
%ZONESOF The outline of the housing along z, and its rear wall.
%   [zones, rear] = gbd.cad.plan.zonesOf(b, step)
%
%   b: the bearings of the propeller shaft (gbd.cad.plan.bearingRow); step [mm]: the front
%   face of the wall behind the front nose. zones are the rows [z0 z1 D] of
%   gbd.cad.plan.housingParts: the outline round the stages from the rear face z = 0 to step
%   (D NaN), then the nose (gbd.cad.plan.noseOf) up to the end of the last bearing. Where the
%   first bearing stands wholly behind the rear wall, a second nose reaches back to it.
%   rear is a function: rear(seats) gives the walls (gbd.cad.plan.wall) at the rear, with
%   the seats {xy, bearings} of the other shafts and that of b(1) where it stands there.

w = gbd.cad.rule('housing_wall');
D = gbd.cad.plan.noseOf(b);
zones = [0, step, NaN; step, b(end).z + b(end).B, D];
if b(1).z + b(1).B <= 0
    zones = [b(1).z, 0, D; zones];
    rear = @(seats) [gbd.cad.plan.wall('rear', 'nose', b(1).z, {[0 0], b(1)}), ...
        gbd.cad.plan.wall('rear', 'rear', w / 2, seats, [0 0 D - 2 * w])];
elseif b(1).z < step - w - 1e-6 && b(1).z < w
    rear = @(seats) gbd.cad.plan.wall('rear', 'rear', 0, [seats; {[0 0], b(1)}]);
else
    rear = @(seats) gbd.cad.plan.wall('rear', 'rear', 0, seats);
end
end
