function C = cooler(Q_W, m_oil, cp_oil, T_out, T_air, m_air)
%COOLER The size of an air-oil cooler for a heat, by effectiveness and NTU.
%   C = gbd.calc.lube.cooler(Q_W, m_oil, cp_oil, T_out, T_air, m_air) for the heat Q_W [W],
%   the oil m_oil [kg/s] of cp_oil [J/(kg K)] that leaves at T_out [°C] and the air m_air
%   [kg/s] that enters at T_air [°C]:
%     T_in       oil inlet, T_out + Q/(m cp) [°C]
%     T_air_out  air outlet [°C]
%     eps        effectiveness needed, Q/(C_min (T_in - T_air)) [-]; NaN when the oil
%                would leave no warmer than the air
%     NTU, UA    transfer units [-] and conductance [W/K] of a cross-flow cooler with both
%                streams unmixed: eps = 1 - exp((exp(-Cr NTU^0.78) - 1) NTU^0.22/Cr) solved
%                for NTU; NaN when no such cooler exists, eps being NaN or not below that of
%                NTU 50, the end of the search
%   Without heat eps, NTU and UA are 0.
%   Source: M. Wetter, LBNL-42354 (1999), Table 1 and Eq. 15. cp of air 1007 J/(kg K), as
%   in the earlier project (calc/lubrication/lb_cooler.m).

CP_AIR = 1007;
C = struct('T_in', T_out + Q_W / (m_oil * cp_oil), 'T_air_out', T_air + Q_W / (m_air * CP_AIR), ...
    'eps', NaN, 'NTU', NaN, 'UA', NaN);
if Q_W == 0
    [C.eps, C.NTU, C.UA] = deal(0);
    return
end
if ~(T_out > T_air)
    return
end
caps = [m_oil * cp_oil, m_air * CP_AIR];
Cr = min(caps) / max(caps);
C.eps = Q_W / (min(caps) * (C.T_in - T_air));
miss = @(N) 1 - exp(N^0.22 / Cr * (exp(-Cr * N^0.78) - 1)) - C.eps;
if miss(1e-9) < 0 && miss(50) > 0
    C.NTU = fzero(miss, [1e-9, 50]);
    C.UA = C.NTU * min(caps);
end
end
