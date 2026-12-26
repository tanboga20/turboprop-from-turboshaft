function S = overtorque(k, T_in, rise, flash, T_S)
%OVERTORQUE The room a gear mesh has to its scuffing temperature at a larger torque.
%   S = gbd.therm.overtorque(k, T_in, rise, flash, T_S), [middle worst], 1 at the limit
%     k         torque as a multiple of the one the temperatures belong to
%     T_in      oil at the inlet [°C]
%     rise      how much hotter than it the teeth are, the best estimate and the worst [K]
%     flash     flash temperature of the mesh (gbd.therm.flash) [K]
%     T_S       mean scuffing temperature of the oil [°C]
%   S = (T - T_in)/(k T_t + k^0.95 T_f), the room between the oil and its scuffing temperature
%   over the rise the teeth take of it. The rise T_t grows with the heat and so with the torque;
%   the flash temperature T_f with the load to the power 0.75 and with the friction, which takes
%   another 0.2 (gbd.therm.flash). The middle stands against the mean scuffing temperature, the
%   worst against the temperature at which one gear in ten scuffs (gbd.therm.scuff). At k = 1 both
%   judge as gbd.therm.scuff does.

limit = gbd.therm.scuff(0, T_S, T_S);
S = ([limit.mean, limit.low] - T_in) ./ (k * rise([1, end]) + k^0.95 * flash);
end
