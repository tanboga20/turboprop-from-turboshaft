function [T, W] = benchmark()
%BENCHMARK The temperatures of the network against those measured in a real gearbox.
%   T = gbd.therm.benchmark() is a table with a row per part and torque of the planetary stage
%   of the UH-60A helicopter (gbd.therm.helicopter, NASA TP-2911), at 25, 50, 75 and 100 % of
%   its full torque:
%     part            'sun', 'ring' or 'planet_bearing' (its inner ring)
%     f_T             the share of the full torque
%     measured        the temperature measured [°C]
%     mid, lo, hi     that of the network: middle coefficients, and its range
%     difference      mid - measured [K]
%     limit           the difference allowed [K]
%     inside          whether the difference stays below the limit
%   [T, W] = gbd.therm.benchmark() also gives the row of each part with its largest difference.
%   The limit of 15 K was set before anything was compared. It is not a published value.

LIMIT = 15;
persistent known coefficients
c = gbd.therm.coef();
if isempty(known) || ~isequaln(c, coefficients)
    part = ["sun"; "ring"; "planet_bearing"];
    known = table();
    for f_T = [0.25, 0.50, 0.75, 1.00]
        H = gbd.therm.helicopter(f_T);
        t = table(part, repmat(f_T, 3, 1), H.measured(:), H.mid(:), H.lo(:), H.hi(:), 'VariableNames', ...
            {'part', 'f_T', 'measured', 'mid', 'lo', 'hi'});
        known = [known; t]; %#ok<AGROW>
    end
    known.difference = known.mid - known.measured;
    known.limit = repmat(LIMIT, height(known), 1);
    known.inside = abs(known.difference) < LIMIT;
    coefficients = c;
end
T = known;
W = T([], :);
for p = unique(T.part, 'stable').'
    of = T(T.part == p, :);
    [~, k] = max(abs(of.difference));
    W(end + 1, :) = of(k, :); %#ok<AGROW>
end
end
