function G = sections(s, in, I_least, least)
%SECTIONS Per diameter the largest bore at which a shaft is strong enough.
%   G = gbd.size.sections(s, in)
%   G = gbd.size.sections(s, in, I_least, least)
%
%   s is the shaft as gbd.arch.parts gives it, with the fields key, d_o, T, M_alt, F_a, T_lim, M_lim and
%   F_a_lim; in are the sizing inputs. I_least is the moment of inertia it needs for its deflection
%   and its tilt [mm^4] (0), least a diameter it may not go below [mm] (0).
%   G has a row [d_o d_i] [mm] per diameter, from the thinnest up. At each of them the shaft is strong
%   enough (shaft_check), has I_least, a bore of at most gbd.size.limits().thin of its diameter
%   and enough steel below the teeth of its spline (gbd.size.core); a smaller bore holds all of it as
%   well. The propeller shaft holds an accessory gearbox on it too (gbd.size.boxShare). Diameters below that of s come too: a thicker wall carries the same moment at 0.88 of the
%   diameter, (1 - thin^4)^(1/3). Of the propeller shaft G has the sections that the published flange
%   goes round, and all when there are none. gbd.size.shafts takes its sections from here, and
%   gbd.goal.leanShafts those of the propeller shaft.

if nargin < 3
    I_least = 0;
end
if nargin < 4
    least = 0;
end
lim = gbd.size.limits();
D = s.d_o - in.shaft_step * thinner(s.d_o, in, lim):in.shaft_step:min(s.d_o + lim.more, in.shaft_d_max);
D = D(D >= least);
G = zeros(numel(D), 2);
for k = 1:numel(D)
    most = -1;
    if D(k)^4 >= I_least * 64 / pi
        most = floor(min(lim.thin * D(k), (D(k)^4 - I_least * 64 / pi)^(1 / 4)) + 1e-9);
    end
    if ~strcmp(s.key, 'prop') && most >= 0
        t = gbd.size.core(s.T_lim, D(k), 0:most, in);
        most = nnz(t(:, 1) <= t(:, 2)) - 1;
    end
    most = largest(@(b) shaft_check(D(k), b, s.T, s.M_alt, s.F_a, s.T_lim, s.M_lim, s.F_a_lim, in).ok, most);
    if strcmp(s.key, 'prop')
        most = largest(@(b) gbd.size.boxShare(s, D(k), b, in) <= 100, most);
    end
    G(k, :) = [most, most];
    if strcmp(s.key, 'prop') && isfinite(in.nose_room)
        G(k, 2) = largest(@(b) gbd.cad.plan.flangeNose(in, D(k), b, in.nose_room) <= in.nose_room, most);
    end
end
if ~any(G(:, 2) >= 0)                       % the flange stays an open condition
    G(:, 2) = G(:, 1);
end
G = [D(G(:, 2) >= 0)', G(G(:, 2) >= 0, 2)];
end

function n = thinner(d_o, in, lim)
% How many steps the diameter may go down.
n = floor((1 - (1 - lim.thin^4)^(1 / 3)) * d_o / in.shaft_step);
end

function b = largest(holds, most)
% The largest bore up to most [mm] at which holds is true, -1 when there is none.
b = most;
if most < 0 || holds(most)
    return
end
[b, high] = deal(-1, most);
while high - b > 1
    mid = floor((b + high) / 2);
    if holds(mid)
        b = mid;
    else
        high = mid;
    end
end
end
