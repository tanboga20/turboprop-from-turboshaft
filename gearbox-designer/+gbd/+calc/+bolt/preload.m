function r = preload(t, Rp02, nu, muG, muK, DKm)
%PRELOAD The assembly preload of a bolt and the torque that tightens it.
%   r = gbd.calc.bolt.preload(t, Rp02, nu, muG, muK, DKm) for the thread t
%   (gbd.calc.bolt.thread), the proof strength Rp02 [MPa], the yield utilisation nu
%   (the equivalent stress at assembly over Rp02), the friction coefficients of the
%   thread muG and of the head bearing face muK and the mean bearing diameter DKm [mm]
%   has the fields, in this order:
%     F_M      assembly preload [N], the relation of VDI 2230-1 as the textbook explains
%              it (Springer Handbook of Mechanical Engineering (2021), 15.2.3, p. 535,
%              (15.56), (15.57)):
%                F_M = As nu Rp02 / sqrt(1 + 3 [(3/2)(d2/d0)(P/(pi d2) + 1.155 muG)]^2)
%     M_A      tightening torque [N·m] from the thread mechanics (the same book,
%              pp. 533-535, (15.19), (15.49)-(15.54)):
%                M_A = F_M [(d2/2) tan(phi + rho') + muK DKm/2] / 1000,
%                tan phi = P/(pi d2), tan rho' = muG/cos 30°
%     M_A_apx  the common approximate form [N·m] ((15.55), the shared decision):
%                F_M (0.16 P + 0.58 d2 muG + DKm muK/2) / 1000
%     phi_deg  lead angle phi [°]
%     rho_deg  friction angle of the thread rho' [°]
%   An invalid input (NaN) gives NaN.

phi = atan(t.P ./ (pi * t.d2));
rho = atan(muG ./ cosd(30));
F_M = t.As .* nu .* Rp02 ./ sqrt(1 + 3 * (1.5 * t.d2 ./ t.d0 .* (t.P ./ (pi * t.d2) + 1.155 * muG)).^2);
M_A = F_M .* (t.d2 / 2 .* tan(phi + rho) + muK .* DKm / 2) / 1000;
M_A_apx = F_M .* (0.16 * t.P + 0.58 * t.d2 .* muG + DKm .* muK / 2) / 1000;
r = struct('F_M', F_M, 'M_A', M_A, 'M_A_apx', M_A_apx, 'phi_deg', phi * 180 / pi, ...
    'rho_deg', rho * 180 / pi);
end
