function Z = missionFactor(n, t, T, part, steel)
%MISSIONFACTOR Life factor of a gear for a mission of several torques.
%   Z = gbd.std.iso6336.missionFactor(n, t, T, part, steel)
%
%   n is the number of load cycles of the gear in its whole life, t the shares of the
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

t = t(:) / sum(t);
T = T(:);
if ~(isscalar(n) && n >= 0) || any(~(t >= 0)) || any(~(T >= 0)) || ~any(T(t > 0) > 0)
    error('gbd:std:mission', 'A mission needs load cycles, shares and torques that are not negative.');
end
use = t > 0 & T > 0;
a = T(use);
if strcmp(part, 'flank')
    a = sqrt(a);
end
n = n * t(use);
c = gbd.std.iso6336.lifeCurve(part, steel);

% many cycles: every step lies on the last line of the curve and the sum has a closed root,
% Z = (N_knee / (n sum t_i a_i^p))^(1/p)
q = c.p(2);
Z = (c.N(2) / sum(n .* a.^q))^(1 / q);
if Z * max(a) <= 1
    return
end

% otherwise the root lies between the factor of all cycles at the largest stress and that
% of the most damaging step alone
top = c.Z(1) / max(a);
lo = gbd.std.iso6336.lifeFactor(sum(n), part, steel) / max(a);
hi = min([gbd.std.iso6336.lifeFactor(n, part, steel) ./ a; top]);
if damage(hi) <= 1
    Z = hi;
    return
end
z = log([lo hi]);
x = z(2);
for k = 1:100
    [D, slope] = damage(exp(x));
    f = log(D);
    if abs(f) < 1e-13
        break
    end
    z(1 + (f > 0)) = x;
    x = x - f / slope;                      % Newton on log D over log Z
    if ~(x > z(1) && x < z(2))
        x = mean(z);
    end
    if diff(z) < 1e-15
        break
    end
end
Z = exp(x);

    function [D, slope] = damage(Z)
        % The damage sum at Z and its slope d(log D)/d(log Z).
        s = min(Z * a, c.Z(1));             % rounding: never above the static value here
        u = n ./ gbd.std.iso6336.lifeCycles(s, part, steel);
        D = sum(u);
        slope = sum(u .* c.p(1 + (s <= 1))') / D;
    end
end
