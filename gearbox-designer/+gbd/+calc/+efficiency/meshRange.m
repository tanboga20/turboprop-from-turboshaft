function [line, v] = meshRange(line, v)
%MESHRANGE The load and the speed the friction of a gear mesh is calculated with.
%   [line, v] = gbd.calc.efficiency.meshRange(line, v) takes the load on the teeth per
%   millimetre of face width, line = F_bt/b [N/mm], and the pitch line speed v [m/s], arrays,
%   and holds them inside the range of the relation for the coefficient of friction
%   (gbd.calc.efficiency.meshLoss): a load below 150 N/mm counts as 150 N/mm and a speed
%   above 50 m/s as 50 m/s (ISO/TR 14179-2:2001, the limits to its formula (12), page 12).

line = max(line, 150);
v = min(v, 50);
end
