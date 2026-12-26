function [J, range] = propInertia(m_kg, D_m)
%PROPINERTIA A propeller's polar moment of inertia from its mass and diameter, an estimate [kg·m²].
%   J = gbd.phys.propInertia(m_kg, D_m) = 0.40 m D²/12 with the propeller mass [kg] and
%   diameter [m]. m D²/12 is the uniform thin rod about its centre (OpenStax University
%   Physics 1, section 10.5). A real propeller has less: the mass of a blade per length falls
%   towards the tip, and the hub and the spinner sit at the centre. Published propellers
%   have 0.32 to 0.39 of it:
%     0.38           a model propeller, 3.18 lb, 20.25 in, 41.4 lb·in² (NASA TN D-1806, PDF
%                    p. 6, 8, 28): the only document that gives all three values
%     0.32           the propeller of the T56-A-1's design load case, 453.6 kg, 203.4 kg·m²
%                    (SAE 550075, PDF p. 2), taken with the 4.115 m of the 501-D13
%                    installation (NASA CR-135192, PDF p. 21)
%     0.35 to 0.39   a four-blade propeller of 4.115 m and 237.3 kg·m² (NASA TN D-659, PDF
%                    p. 32), taken with 429 to 478 kg, the masses of propellers of its size
%                    (FAA TCDS P-898, p. 1, for the lowest)
%   A second way agrees: USAAMRDL TR-73-34B, eq. (16), PDF p. 67, gives solid metal blades
%   0.48 of m D²/12 with the mass of the blades, about half that of the propeller (eq. (5),
%   PDF p. 59), and hollow steel blades 0.60: 0.24 to 0.37 without the hub.
%   0.40 lies just above them all, so the gyroscopic moment and the shaft lie on the safe side.
%   [J, range] = ... gives the smallest and the largest value too, 0.30 and 0.40 m D²/12, for
%   one propeller.
%   NaN for an input that is not given (NaN) or not positive.

rod = m_kg .* D_m.^2 / 12;
rod(~(m_kg > 0 & D_m > 0)) = NaN;
J = 0.40 * rod;
range = [0.30 * rod, J];
end
