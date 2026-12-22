function sh = largestCheck(loads, d_start, in)
%LARGESTCHECK The shaft check at the largest diameter legacy size_shaft tries.
%   sh = largestCheck(loads, d_start, in): legacy shaft_check at the last outer diameter
%   of d_start : shaft_step : shaft_d_max (the steps of size_shaft.m:14-20), the bore
%   shaft_bore times it, under loads, the cell {T, M_alt, F_a, T_lim, M_lim, F_a_lim} the
%   block gives size_shaft. The shaft blocks give it when no diameter passes: the check
%   of the stiffest shaft tried, which a message names (gbd.arch.layout.shaftReading).

d = d_start : in.shaft_step : in.shaft_d_max;
sh = shaft_check(d(end), in.shaft_bore * d(end), loads{:}, in);
end
