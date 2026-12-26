function [slope, F_0] = bearingSplit(key, F, share, gear)
%BEARINGSPLIT The load of a main bearing: what follows the torque, and what stays.
%   [slope, F_0] = gbd.calc.efficiency.bearingSplit(key, F, share, gear) for the loads F [N] of
%   the bearing key in the steps of a mission with the torque shares share. slope [N] is the
%   part that follows the torque, at a share of 1, F_0 [N] the constant one. One step is
%   enough: the cause of a load tells how it changes, not a comparison of steps.
%     prop_roller_out, prop_roller_in    weight and 1P moment of the propeller stay; a gear on
%                                        the propeller shaft adds gear [N] times the share (0:
%                                        the shaft carries no gear, F may then be one number)
%     every other bearing                teeth alone, or the thrust: follows the torque
%   The design adds the two parts by magnitude (gbd.arch.layout.gearPropShaft).

[full, k] = max(share);
if startsWith(key, 'prop_roller')
    slope = gear;
    F_0 = max(F(min(k, numel(F))) - gear * full, 0);
else
    slope = F(k) / full;
    F_0 = 0;
end
end
