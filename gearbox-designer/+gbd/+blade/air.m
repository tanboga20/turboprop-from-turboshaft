function A = air(h_m)
%AIR The standard air at an altitude: .rho [kg/m³], .a speed of sound [m/s], .mu [Pa·s], .T [K].
%   A = gbd.blade.air(h_m), 0 to 11000 m (gbd.phys.isa). Viscosity by Sutherland's formula
%   with the constants of the U.S. Standard Atmosphere 1976, eq. (51): 1.458e-6 T^1.5/(T + 110.4).
[a, T, rho] = gbd.phys.isa(h_m);
A = struct('rho', rho, 'a', a, 'mu', 1.458e-6 * T^1.5 / (T + 110.4), 'T', T);
end
