function b = bias()
%BIAS What the comparison with a measurement adds on the unfavourable side of a result.
%   b = gbd.therm.bias() has the fields, in K:
%     planet_bearing   the network makes the planet bearing too cold by up to this much with
%                      the middle coefficients: added to its temperature
%     gear             even with the coldest ends of the coefficients the gears of a planetary
%                      stage come out too hot by up to this much at full torque: taken from
%                      them, in proportion to the torque, where a colder gear makes a result
%                      worse
%   Both are the largest differences of gbd.therm.benchmark, rounded up to a whole kelvin
%   (tests/ThermDesignTest compares them). One gearbox was measured, so they are the size of
%   the error to expect, not a bound.

b = struct('planet_bearing', 6, 'gear', 9);
end
