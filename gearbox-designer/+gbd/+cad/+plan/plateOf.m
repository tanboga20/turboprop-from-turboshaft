function plate = plateOf(d, hub_L)
%PLATEOF What the front plate of a planet carrier is held by, for gbd.calc.housingfea.flexPin.
%   plate = gbd.cad.plan.plateOf(d, hub_L): d the bore of the plate, hub_L the length of its hub
%   [mm], 0 when a coupling with thin discs holds it. Fields r_in, the radius of the bore, and
%   r_hold, the radius of the hub: it holds the plate along the axis. Thin discs hold nothing, [].

plate = struct('r_in', d / 2, 'r_hold', []);
if hub_L > 0
    plate.r_hold = gbd.cad.rule('hub_ratio') * d / 2;
end
end
