function S = holeStress(s, n, d, d_o, d_i)
%HOLESTRESS The stress of a hollow shaft beside radial oil holes, and what is left of its strength.
%   S = gbd.cad.oil.holeStress(s, n, d)
%   S = gbd.cad.oil.holeStress(s, n, d, d_o, d_i)   a sleeve that carries the torque of s
%
%   s: a shaft of gbd.arch.parts. n holes of the diameter d [mm] lie evenly round it in one
%   plane. Fields of S:
%     n, d_mm, d_o, d_i    holes and diameters [mm]
%     T_Nm, T_lim_Nm       the torque at take-off and at the largest transient
%     tau_MPa              the shear stress at the outside at T_lim without holes,
%                          16 T D/(pi (D^4 - d^4))
%     hoop_MPa             the stress at the bore from the speed, rho w^2/4 ((3 + nu) ro^2 +
%                          (1 - nu) ri^2)
%     sigma_MPa            the largest stress beside a hole at T_lim: four times the shear stress
%                          of the section without the strips the holes take out, and hoop
%     limit_MPa, safety_yield    the yield strength of the shafts of the design and its share
%     safety_start         against a crack from the starts: at every start the stress rises from
%                          0 to that of the take-off torque. Goodman, half of it as amplitude and
%                          half as mean, with the endurance limit S_e of the shaft
%     safety               the smaller of the two
%   Four times the shear stress is the known value for a small round hole in a wide plate under
%   pure shear, pulled along one diagonal and pressed along the other. Assumptions of the app:
%   it holds for the holes of a thick tube too, the torque of the flight hardly swings, and a
%   shaft that would bear endless starts needs no further margin.

if nargin < 4
    [d_o, d_i] = deal(s.d_o, s.d_i);
end
[ro, ri] = deal(d_o / 2, d_i / 2);
in = s.in;
NU = 0.3;
J = pi / 2 * (ro^4 - ri^4);
left = J - n * d * (ro^3 - ri^3) / 3;                      % without the strips of the holes
w = s.n * 2 * pi / 60;
hoop = in.rho_steel * w^2 / 4 * ((3 + NU) * ro^2 + (1 - NU) * ri^2) * 1e-3;      % kg/mm³ and mm: MPa
at = @(T) 4 * T * 1e3 * ro / left + hoop;                  % MPa
S = struct('n', n, 'd_mm', d, 'd_o', d_o, 'd_i', d_i, 'T_Nm', s.T, 'T_lim_Nm', s.T_lim, ...
    'tau_MPa', s.T_lim * 1e3 * ro / J, 'hoop_MPa', hoop, 'sigma_MPa', at(s.T_lim), 'limit_MPa', in.shaft_sy, ...
    'safety_yield', in.shaft_sy / at(s.T_lim), ...
    'safety_start', 1 / (at(s.T) / 2 / s.ref.sh.S_e + at(s.T) / 2 / in.shaft_su), 'safety', NaN);
S.safety = min(S.safety_yield, S.safety_start);
end
