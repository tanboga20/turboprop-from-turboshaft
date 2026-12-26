function m = gearMass(d, b, r, rho)
%GEARMASS The mass of accessory gears [kg].
%   m = gearMass(d, b, r, rho) for pitch diameters d and face widths b [mm], arrays of one
%   size, the rules r (gbd.agb.rules) and the density rho [kg/mm³]: the disc of the pitch
%   diameter filled to the share fill_small up to 60 mm, fill_large from 120 mm on, on a
%   straight line between them.

fill = r.fill_small + (r.fill_large - r.fill_small) * min(max((d - 60) / 60, 0), 1);
m = rho * pi / 4 * d.^2 .* b .* fill;
end
