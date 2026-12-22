function [m, shaft, flange] = propShaftMass(sh, in)
%PROPSHAFTMASS The mass of the propeller shaft with its flange, from its diameters.
%   [m, shaft, flange] = gbd.arch.layout.propShaftMass(sh, in)
%
%   sh is the propeller shaft's size_shaft output (d_o, d_i), in the legacy-form inputs.
%   The shaft is a hollow cylinder of length L_p + a_p/2 + 50 mm (prop_span,
%   prop_overhang), with the flange at its end: legacy rgb_mass 'shaft' and 'flange' as
%   rgb_layout uses them (rgb_layout.m:82-83). shaft and flange are the two terms [kg], m
%   their sum, the propeller shaft's share of the shafts of the mass breakdown. An
%   architecture that sums its shafts adds shaft and flange in its own order; the mass
%   entry shows m (gbd.arch.entries.mass, m_shaft,prop).

shaft = rgb_mass('shaft', in, sh.d_o, sh.d_i, in.prop_span + 0.5 * in.prop_overhang + 50);
flange = rgb_mass('flange', in, sh.d_o);
m = shaft + flange;
end
