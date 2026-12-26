function r = pressFit(p)
%PRESSFIT A cylindrical press fit by the thick-walled cylinder, elastic.
%   r = gbd.calc.shafthub.pressFit(p) for the press fit p, a struct with the fields (the
%   input ids of gbd.calc.shafthub.spec, the deviations as numbers):
%     DF_mm, DAa_mm, DIi_mm, LF_mm   joint diameter, hub outer diameter, shaft bore (0:
%                                    solid shaft), joint length [mm]
%     ES_um, EI_um, es_um, ei_um     limit deviations of the hole and the shaft [µm]
%     RzA_um, RzI_um, smooth         roughness of hub bore and shaft [µm] and the
%                                    smoothing factor s
%     EA_MPa, EI_MPa, nuA, nuI       elastic moduli [MPa] and Poisson's ratios of hub
%                                    and shaft
%     mu, alphaA, clear_rel          coefficient of friction, thermal expansion of the
%                                    hub [1/K], joining clearance over D_F
%   r has the fields
%     U_max, U_min      es - EI and ei - ES, the largest and smallest interference [mm]
%     dU                s (Rz_A + Rz_I), the interference lost by smoothing [mm]
%     Uw_min, Uw_max    U - dU, the interference that acts [mm]
%     p_min, p_max      the joint pressure [MPa],
%                       U_w/(D_F [(1/E_A)((1 + Q_A^2)/(1 - Q_A^2) + nu_A)
%                                  + (1/E_I)((1 + Q_I^2)/(1 - Q_I^2) - nu_I)])
%                       with Q_A = D_F/D_Aa and Q_I = D_Ii/D_F
%     T_min, T_max      mu p pi D_F^2 L_F/2, the torque friction carries [N·m]
%     sigma_hub         2 p_max/(1 - Q_A^2), the equivalent stress at the hub bore by
%                       Tresca [MPa]
%     sigma_shaft       2 p_max/(1 - Q_I^2) in a hollow shaft, p_max in a solid one [MPa]
%     T_joint           T_room + (U_max + clear_rel D_F)/(alpha_A D_F), the hub
%                       temperature for joining by heating [°C], the shaft at room
%                       temperature
%   Sources: Springer Handbook of Mechanical Engineering, 2nd ed. (2021), 15.4.2 (book
%   p. 555-560: (15.91) torque, (15.98)-(15.101) adhesion, smoothing and oversize,
%   (15.104) joining temperature with S_e = 1e-3 D_F), the DIN 7190-1 approach; the ITU
%   course note Mil-Gobek (V. Temiz) p. 37 (torque), p. 46-47 (Tresca stresses), p. 52
%   (interference and pressure), p. 39 (joining temperature). The deformations are
%   elastic; a negative U_w gives a negative pressure (no joint), which the caller
%   reports.

T_ROOM = 20;      % °C, the reference temperature of dimensional specification (ISO 1:2016)

QA = p.DF_mm / p.DAa_mm;
QI = p.DIi_mm / p.DF_mm;
U_max = (p.es_um - p.EI_um) / 1000;
U_min = (p.ei_um - p.ES_um) / 1000;
dU = p.smooth * (p.RzA_um + p.RzI_um) / 1000;
Uw_min = U_min - dU;
Uw_max = U_max - dU;
flex = p.DF_mm * ((1 / p.EA_MPa) * ((1 + QA^2) / (1 - QA^2) + p.nuA) ...
    + (1 / p.EI_MPa) * ((1 + QI^2) / (1 - QI^2) - p.nuI));
p_min = Uw_min / flex;
p_max = Uw_max / flex;
torque = @(pF) p.mu * pF * pi * p.DF_mm^2 * p.LF_mm / 2 / 1000;     % N·mm to N·m
sigma_shaft = p_max;
if p.DIi_mm > 0
    sigma_shaft = 2 * p_max / (1 - QI^2);
end
r = struct('U_max', U_max, 'U_min', U_min, 'dU', dU, 'Uw_min', Uw_min, 'Uw_max', Uw_max, ...
    'p_min', p_min, 'p_max', p_max, 'T_min', torque(p_min), 'T_max', torque(p_max), ...
    'sigma_hub', 2 * p_max / (1 - QA^2), 'sigma_shaft', sigma_shaft, ...
    'T_joint', T_ROOM + (U_max + p.clear_rel * p.DF_mm) / (p.alphaA * p.DF_mm));
end
