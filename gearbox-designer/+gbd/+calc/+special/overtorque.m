function i = overtorque(G, x)
%OVERTORQUE The teeth and bearings under an overtorque that lasts for minutes.
%   i = gbd.calc.special.overtorque(G, x) is the item list (gbd.calc.special.item) for the parts G
%   of gbd.calc.special.readParts and
%     x.k         torque as a multiple of the take-off torque
%     x.minutes   how long it lasts
%     x.T_in      highest temperature of the oil at the inlet [°C]
%     x.rise      how much the oil warms up at the take-off [K]
%     x.T_index   the highest scoring index allowed [°C]
%     x.SH, x.SF, x.s0   the safety factors required of flank, root and bearing
%   Teeth: the static safety factor, its life factor replaced by that of the load cycles in this
%   time (gbd.calc.special.lifeFactors): 15 minutes are a finite life, neither one overload nor
%   endless running.
%   Scuffing: S = (T_index - T_b)/(k^0.75 dT), the room the index has over the rise it takes, with
%   T_b = T_in + k rise/2, the mean temperature of the oil. The rise of the index goes with the
%   load to the power 0.75 (gbd.calc.film.index).
%   Bearings: C_0/P_0 at this torque.
%   14 CFR 33.84 and CS-E 820 ask for 15 minutes at the largest overtorque with the gearbox oil at
%   its highest temperature, for an engine with a free power turbine and only when such an
%   overtorque is to be approved.

i = gbd.calc.special.item();
T_b = x.T_in + x.k * x.rise / 2;
for q = G.teeth
    [Z, Y] = gbd.calc.special.lifeFactors(max(1, q.cyc_min * x.minutes), q.Z_st, q.Y_st);
    i(end + 1) = gbd.calc.special.item('overtorque', q.name, 'flank', q.SH / sqrt(x.k) * Z / q.Z_st, x.SH); %#ok<AGROW>
    i(end + 1) = gbd.calc.special.item('overtorque', q.name, 'root', q.SF / x.k * Y / q.Y_st, x.SF); %#ok<AGROW>
    if q.dT_K > 0
        i(end + 1) = gbd.calc.special.item('overtorque', q.name, 'scuffing', (x.T_index - T_b) / (x.k^0.75 * q.dT_K)); %#ok<AGROW>
    end
end
for q = G.rollers
    i(end + 1) = gbd.calc.special.item('overtorque', q.name, 'raceway', q.C0 / hypot(x.k * q.P_T + q.P_0, q.F_c), x.s0); %#ok<AGROW>
end
end
