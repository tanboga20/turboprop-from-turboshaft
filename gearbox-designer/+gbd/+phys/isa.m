function [a, T, rho, p] = isa(h_m)
%ISA International Standard Atmosphere, troposphere (0-11000 m), scalar input.
%   [a, T, rho, p] = gbd.phys.isa(h_m)
%   a [m/s], T [K], rho [kg/m^3], p [Pa].
    if h_m < 0 || h_m > 11000
        error('gbd:isa:range', ...
            'ISA altitude %.1f m is outside the supported 0-11000 m range.', h_m);
    end
    R  = 287.05287;
    T0 = 288.15;
    T  = T0 - 0.0065 * h_m;
    p  = 101325 * (T / T0)^5.25588;
    rho = p / (R * T);
    a  = sqrt(1.4 * R * T);
end
