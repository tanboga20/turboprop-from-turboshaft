function T = colder(T, planetary, worst, sense, f_T)
%COLDER The gears of a planetary stage colder where that makes a result worse.
%   T = gbd.therm.colder(T, planetary, worst, sense, f_T) for the temperatures T of the nodes
%   (a row) at the share f_T of the full torque, a mask planetary of the nodes that are gears
%   of a planetary stage, the change worst of a result per kelvin of each node, and sense, 'hi'
%   where a high value of the result is the bad one, else 'lo'. The network makes these gears
%   too hot (gbd.therm.benchmark), and gbd.therm.bias has by how much at full torque.

sign = 1;
if strcmp(sense, 'lo')
    sign = -1;
end
T = T - gbd.therm.bias().gear * f_T * (planetary(:).' & sign * worst(:).' < 0);
end
