function Z = missionFactor(n, t, T, part, steel)
%MISSIONFACTOR Life factor of a gear for a mission of several torques.
%   Z = gbd.std.iso6336.missionFactor(n, t, T, part, steel)
%
%   n is the number of load cycles of the gear in its whole life, of any size (one for each
%   gear; Z has its size), t the shares of the
%   steps of the mission in them (divided by their sum) and T the torque of each step over
%   the torque the gear is rated at; part and steel name the life curve
%   (gbd.std.iso6336.lifeCurve).
%
%   ISO 6336-6:2019 asks for the safety factor at which the damage of all steps adds up to
%   one (5.4 with Formulas (1) to (3)): sum n_i/N_i = 1 with N_i read at S times the
%   stress of the step. While the load factors do not change with the torque, that stress
%   is sigma_i = sigma a_i with a_i = sqrt(T_i) on the flank and a_i = T_i at the root
%   (Formulas (4) and (5)), and S = sigma_lim Z/sigma, so that S leaves the sum:
%
%       sum over i of  t_i n / N(Z a_i)  =  1
%
%   Z is its root. Put into the rating at the full torque in place of Z_NT or Y_NT it gives
%   the safety factor of the damage sum, for any size of the gear. A single step at the
%   full torque gives gbd.std.iso6336.lifeFactor(n). A step without torque does no damage.
%   Without load cycles, n = 0, Z is that of the static strength. The largest step stays
%   within the static value of the curve, Z max(a_i) <= Z_static.
%   Error gbd:std:mission when no step carries a torque or a share or a torque is negative.

t = reshape(t, 1, []) / sum(t);
T = reshape(T, 1, []);
if ~all(n(:) >= 0) || any(~(t >= 0)) || any(~(T >= 0)) || ~any(T(t > 0) > 0)
    error('gbd:std:mission', 'A mission needs load cycles, shares and torques that are not negative.');
end
use = t > 0 & T > 0;
a = T(use);
if strcmp(part, 'flank')
    a = sqrt(a);
end
N = n(:) * t(use);                          % a row for each gear, a column for each step
c = gbd.std.iso6336.lifeCurve(part, steel);

% all steps on the long branch: the sum has one power, and the root a closed form
q = c.p(2);
Z = reshape((c.N(2) ./ sum(N .* a.^q, 2)).^(1 / q), size(n));
open = find(Z(:) * max(a) > 1);
if isempty(open)
    return
end

% else between the factor of all cycles at the largest step and the least any step allows
N = N(open, :);
top = c.Z(1) / max(a);
lo = gbd.std.iso6336.lifeFactor(sum(N, 2), part, steel) / max(a);
hi = min(min(gbd.std.iso6336.lifeFactor(N, part, steel) ./ a, [], 2), top);
ends = damage(hi) <= 1;                     % the largest step at its static value
[lo, hi, x] = deal(log(lo), log(hi), log(hi));
done = ends;
for k = 1:100
    [D, slope] = damage(exp(x));
    f = log(D);
    done = done | abs(f) < 1e-13 | hi - lo < 1e-15;
    if all(done)
        break
    end
    over = f > 0;                           % the damage grows with Z
    hi(over & ~done) = x(over & ~done);
    lo(~over & ~done) = x(~over & ~done);
    y = x - f ./ slope;                     % Newton on log D over log Z
    out = ~(y > lo & y < hi);
    y(out) = (lo(out) + hi(out)) / 2;
    x(~done) = y(~done);
end
Z(open) = exp(x);

    function [D, slope] = damage(Z)
        % The damage sum of each gear at its Z and the slope d(log D)/d(log Z).
        s = min(Z .* a, c.Z(1));            % rounding: never above the static value here
        u = N ./ gbd.std.iso6336.lifeCycles(s, part, steel);
        D = sum(u, 2);
        slope = sum(u .* reshape(c.p(1 + (s <= 1)), size(s)), 2) ./ D;
    end
end
