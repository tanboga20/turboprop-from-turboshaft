function W = shoulderWidth(n)
%SHOULDERWIDTH The width [mm] of the shoulder of a bearing liner with n bearings beside it.
%   W = gbd.cad.plan.shoulderWidth(n), n = 1 or 2: the oil drilling liner_drill, a land
%   liner_land on both sides of it, and running_clearance to the turning cage and inner ring
%   for each bearing (gbd.cad.plan.linerSeat).

W = gbd.cad.rule('liner_drill') + 2 * gbd.cad.rule('liner_land') + n * gbd.cad.rule('running_clearance');
end
