function J = propInertiaBound(m_kg, D_m)
%PROPINERTIABOUND An upper bound of a propeller's polar moment of inertia [kg·m²].
%   J = gbd.phys.propInertiaBound(m_kg, D_m) = m D²/12 with the propeller mass [kg] and
%   diameter [m]: the uniform thin rod about its centre (OpenStax University Physics 1,
%   section 10.5). A bound because the mass of a blade per length falls towards the tip and
%   the hub and the spinner sit at the centre.
%   Published values are 0.32 to 0.39 of it: the propeller of the T56-A-1's design load case
%   (453.6 kg, 203.4 kg·m², data/propellers.csv, taken with the 4.115 m of the 501-D13
%   installation, NASA CR-135192, PDF p. 21); a four-blade propeller of 4.115 m and
%   237.3 kg·m² (NASA TN D-659, PDF p. 32), taken with the 429 kg of the 606 propeller of
%   that size (FAA TCDS P-898, p. 1); a model propeller (3.18 lb, 20.25 in, 41.4 lb·in²,
%   NASA TN D-1806, PDF p. 6, 8, 28). A gyroscopic moment taken with J is therefore 2.6 to
%   3.1 times too large.
%   NaN for an input that is not given (NaN) or not positive.

J = m_kg .* D_m.^2 / 12;
J(~(m_kg > 0 & D_m > 0)) = NaN;
end
