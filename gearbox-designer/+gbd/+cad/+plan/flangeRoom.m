function room = flangeRoom(params)
%FLANGEROOM The largest propeller shaft [mm] that the published flange of the propeller leaves room for.
%   room = gbd.cad.plan.flangeRoom(params), params the inputs of the run (res.params): the bolt
%   circle less two bolt diameters, half the width of a bolt head being one of them (gbd.cad.plan.
%   propFlange). Inf for a propeller whose flange is not published.

F = gbd.cad.plan.propFlange(params, 1);
room = F.circle - 2 * F.d_bolt;
if isnan(room)
    room = Inf;
end
end
