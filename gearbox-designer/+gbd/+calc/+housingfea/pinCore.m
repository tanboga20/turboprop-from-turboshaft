function [c, angle] = pinCore(p, in, n_c, tilt)
%PINCORE Whether the core of a flexible planet pin bears its load and the tilt of the carrier.
%   [c, angle] = gbd.calc.housingfea.pinCore(p, in, n_c, tilt): p a pin of gbd.calc.housingfea.flexPin
%   (d, l, a, P, P_max, swing), in the inputs of the run, n_c [rpm] the speed of the carrier, tilt [rad] the
%   tilt of the core at the rated load, once a turn, and, as a second value, at the largest one.
%   The load bends the core most at its two ends, the tilt bends it evenly: E d/2 tilt/l.
%   c is a check as in flexPin (id 'core', value, limit, unit, D, ok). angle [rad]: the largest tilt it bears
%   for the whole life and, as a second value, the largest one at P_max below the yield strength over 1.5.

if isfield(in, 'shaft_rho')                          % shafts of titanium: the pin stays steel
    in = gbd.mat.put(in, struct('shaft', '4340'));
end
E = in.shaft_E;
yield = in.shaft_sy / gbd.audit.limit('joint_yield', 'L');
perLoad = 32 * max(p.a, p.l - p.a) / (pi * p.d^3);
perTilt = E * p.d / 2 / p.l;
cases = gbd.calc.housingfea.loadCases(in, n_c, p.swing);
used = @(t) gbd.calc.housingfea.fatigueSum(in, [cases(:, 1), ...
    p.P * perLoad * cases(:, 2) + perTilt * t * (cases(:, 4) == 2), p.P * perLoad * cases(:, 3)], in.Kf);
c = struct('id', 'core', 'value', p.P_max * perLoad + perTilt * tilt(end), 'limit', yield, 'unit', 'MPa', 'D', used(tilt(1)));
c.ok = c.value <= yield * (1 + 1e-9) && ~(c.D > 1 + 1e-6);
if nargout < 2
    return
end
angle = [0, max((yield - p.P_max * perLoad) / perTilt, 0)];
if used(0) <= 1
    hi = 0.1;
    for k = 1:50
        x = (angle(1) + hi) / 2;
        if used(x) <= 1
            angle(1) = x;
        else
            hi = x;
        end
    end
end
end
