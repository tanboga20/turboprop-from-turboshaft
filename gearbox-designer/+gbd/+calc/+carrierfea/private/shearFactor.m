function kappa = shearFactor(m, nu)
% The shear correction of a round section with a bore of m times its diameter by Cowper
% (J. Appl. Mech. 33, 1966), as given by the article "Timoshenko-Ehrenfest beam theory" of
% Wikipedia: 0.89 without a bore, 0.53 for a thin wall (nu = 0.3).
kappa = 6 * (1 + nu) * (1 + m^2)^2 / ((7 + 6 * nu) * (1 + m^2)^2 + (20 + 12 * nu) * m^2);
end
