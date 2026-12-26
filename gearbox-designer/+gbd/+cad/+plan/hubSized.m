function r = hubSized(part, d, L, H)
%HUBSIZED What the size of a splined hub adds to the list of the sizes the app has set.
%   r = gbd.cad.plan.hubSized(part, d, L, H): the part with the id part has the hub H of
%   gbd.cad.plan.splineHub on a shaft of the diameter d [mm]; L is the length its spline had
%   before. The records of gbd.size.record are the diameter, where a hub of rule('hub_ratio')
%   times d had no room between the pin holes, and the length, where it had to grow. Empty for
%   a hub that finds no room at all: the plan has a finding for it.

r = gbd.size.record();
if ~H.ok
    return
end
wide = gbd.cad.rule('hub_ratio') * d;
if wide > H.room
    r = gbd.size.record('hub_d', part, 'mm', [wide, H.D], 'hub', [H.room, H.sigma, H.sigma_all]);
end
if H.L > L
    r(end + 1) = gbd.size.record('hub_length', part, 'mm', [L, H.L], 'thin', [H.sigma_0, H.sigma, H.sigma_all]);
end
end
