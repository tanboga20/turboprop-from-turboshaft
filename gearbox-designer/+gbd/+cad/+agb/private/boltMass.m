function m = boltMass(d, long)
%BOLTMASS The mass of hexagon bolts of the nominal diameter d and the lengths long [kg].
%   Head across flats 1.6 d and 0.65 d high (about ISO 4014), the shank with its thread as a
%   cylinder of 0.92 d.

m = (sqrt(3) / 2 * (1.6 * d)^2 * 0.65 * d + pi / 4 * (0.92 * d)^2 * long) * gbd.cad.material('carb_steel').rho;
end
