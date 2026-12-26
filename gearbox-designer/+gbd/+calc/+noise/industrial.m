function L = industrial(P_kW)
%INDUSTRIAL The sound power of planetary gear units of industry at a power, to compare with.
%   L = gbd.calc.noise.industrial(P_kW) is the A-weighted sound power level [dB re 1 pW] of the
%   80 % line of ISO 8579-1:2002, Figure B.11: 87.7 + 4.4 lg P for P in kW; about 80 % of the
%   measured units lie below it. NaN outside their power, 6 to 12,500 kW. The units turn at
%   most 16,500 rpm at the input, have cast housings and stand on steel or concrete.
%   It is no method for an aircraft gearbox, so gbd.calc.noise.soundRange does not take it: the
%   AH-64 gearbox measured 110.8 dB at 2109 kW (NASA CR-191057, p. 103), 8.5 dB more.
%   The figure draws the line about 1 dB above the equation printed beside it; the equation
%   is used.

L = NaN;
if P_kW >= 6 && P_kW <= 12500
    L = 87.7 + 4.4 * log10(P_kW);
end
end
