function phi2 = meshPhase(psi, z1, phi1, z2, internal)
%MESHPHASE The turn of a gear that puts its teeth in mesh with those of another.
%   phi2 = gbd.cad.plan.meshPhase(psi, z1, phi1, z2, false)   two external gears
%   phi2 = gbd.cad.plan.meshPhase(psi, z1, phi1, z2, true)    gear 1 inside the ring 2
%
%   Angles in degrees, anticlockwise seen from +Z. A gear turned by phi has a tooth space
%   centred at 90 + phi (gbd.cad.toothSpace). psi is the direction of the line of centres,
%   from gear 1 to gear 2, for a ring from its centre to that of the gear inside. On that
%   line the pitch circles touch; with a1 and a2 the angles from it to a space of each gear,
%   as parts of its pitch,
%     external   a1 + a2 = 1/2 (the space of one lies over a tooth of the other, and the two
%                rims run the opposite way round)
%     internal   a2 = a1 + 1/2
%   up to whole pitches. phi2 lies in [0, 360/z2).

a1 = (90 + phi1 - psi) * z1 / 360;
if internal
    phi2 = psi - 90 + (a1 + 1 / 2) * 360 / z2;
else
    phi2 = psi + 90 + (1 / 2 - a1) * 360 / z2;
end
phi2 = mod(phi2, 360 / z2);
end
