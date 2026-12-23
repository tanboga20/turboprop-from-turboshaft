function q = scuff(f_T, T_teeth, T_S)
%SCUFF The verdict on the scuffing of a gear mesh from the temperature between its teeth.
%   q = gbd.therm.scuff(f_T, T_teeth, T_S)
%     f_T       flash temperature [K], gbd.therm.flash
%     T_teeth   temperature of the teeth [°C], the hotter gear of the pair: the best estimate and
%               the worst one, [mid worst]; one number stands for both
%     T_S       mean scuffing temperature of the oil [°C] (gbd.therm.oilLimits): half of the
%               gears scuff there
%   q has the fields
%     contact   temperature between the teeth [°C], [mid worst]
%     mean      T_S
%     low       the temperature at which one gear in ten scuffs [°C]
%     risk      the share of gears that scuff at contact, [mid worst]
%     state     'pass': the best estimate is not above the mean and the worst not above low
%               'finding': the best estimate is above the mean
%               'unsure': between the two
%               'not_evaluated': a temperature is missing
%     value, limit   the pair of numbers the state rests on: the worst temperature and low, for a
%               finding the best estimate and the mean
%   The scuffing temperatures scatter as a normal distribution with a deviation of 15 % of the
%   mean (AGMA 925-A03, as C. H. Wink gives it, Gear Technology, November/December 2012). The
%   scatter of the friction and of the roughness is part of it, so the worst case holds only the
%   range of the tooth temperature.
%   The pages of the temperatures, of the oil film and of the special cases all judge here.

SPREAD = 0.15;
q = struct('contact', T_teeth([1, end]) + f_T, 'mean', T_S, 'low', T_S * (1 - sqrt(2) * erfcinv(0.2) * SPREAD), ...
    'risk', [NaN, NaN], 'state', 'not_evaluated', 'value', NaN, 'limit', NaN);
if any(isnan([q.contact, T_S]))
    return
end
q.risk = erfc((T_S - q.contact) / (SPREAD * T_S) / sqrt(2)) / 2;
[q.value, q.limit] = deal(q.contact(2), q.low);
if q.contact(1) > T_S
    q.state = 'finding';
    [q.value, q.limit] = deal(q.contact(1), T_S);
elseif q.contact(2) > q.low
    q.state = 'unsure';
else
    q.state = 'pass';
end
end
