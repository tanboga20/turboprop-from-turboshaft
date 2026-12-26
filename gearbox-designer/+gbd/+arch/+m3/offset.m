function [e, g, e_top] = offset(z, a1, a2, da, m, c_min, e_min, D_in)
%OFFSET The smallest offset of M3 at which its two idlers clear and its four meshes phase.
%   [e, g] = gbd.arch.m3.offset(z, a1, a2, da, m, c_min, e_min)
%   [e, g, e_top] = gbd.arch.m3.offset(z, a1, a2, da, m, c_min, e_min)
%   [...] = gbd.arch.m3.offset(z, a1, a2, da, m, c_min, e_min, D_in)
%
%   The input pinion (z1 teeth) at O drives the gears (z2) of two identical idler shafts,
%   whose pinions (z3) drive the output gear (z4) on the propeller shaft at P, the offset
%   e = |OP| from O. z = [z1 z2 z3 z4]; a1 = m1 (z1 + z2)/2 and a2 = m2 (z3 + z4)/2 are the
%   centre distances of the two stages [mm]; da = [d_a1 d_a2 d_a3 d_a4] the tip diameters
%   [mm]; m = [m1 m2] the modules of the stages [mm]; c_min the smallest tip clearance in
%   modules (gbd.arch.m3.ranges); e_min the smallest offset an input asks for
%   (offset_min_mm; NaN for none) [mm]. The idlers sit at Q± = a1 (cos α, ±sin α),
%   symmetric about OP, the triangle O, Q+, P giving the angles at the pinion and at the
%   output gear:
%     cos α = (a1² + e² − a2²)/(2 a1 e),  cos β = (a2² + e² − a1²)/(2 a2 e),  y = a1 sin α.
%   e meets the rules when
%     - |a1 − a2| < e < a1 + a2 (the triangle);
%     - 2y >= d_a2 + c_min m1 and 2y >= d_a3 + c_min m2 (the two idlers clear each other
%       in both planes);
%     - e >= (D_1 + d_a4)/2 + c_min m2 (the input shaft passes the output gear and the
%       propeller shaft the input pinion), D_1 = max(d_a1, D_in): D_in (optional; NaN or
%       left out: none) is the outer diameter of the front bearing of the input shaft
%       [mm], which lies within the face of the output gear in the axial layout, so that
%       the output gear's tip clears it as well as the input pinion's; gbd.arch.m3.run
%       gives it once the input shaft is sized (its offset found first with d_a1);
%     - α <= 90° and β <= 90°, that is e >= √|a1² − a2²| (the idlers lie between O and P,
%       as the housing envelope of gbd.arch.m3.run takes them: a clamp of the search, so
%       that no offset with an idler behind O or beyond P is taken);
%     - e >= e_min, when it is given;
%     - H(e) is an integer (the phasing: identical idlers, each pinion at the same angle
%       to its gear, mesh with the input pinion and the output gear at once),
%       H = (z2/g)(z3 + z4) β/π + (z3/g)(z1 + z2) α/π with g = gcd(z2, z3); the phase
%       equations of the four meshes leave the output gear a mismatch of 2π (g/z2) times
%       the distance of H from the nearest integer, n pitches of the lower idler's gear
%       taken as best fits.
%   The clearances of the idlers hold for y >= y_m = max(d_a2 + c_min m1, d_a3 + c_min m2)/2,
%   which is e within [|x1 − x2|, x1 + x2], x_k = √(a_k² − y_m²), the height of the triangle
%   having one maximum; √|a1² − a2²| lies within this interval (|a1² − a2²| = |x1 − x2|
%   (x1 + x2)), and with the other rules the interval starts at their largest lower end.
%   H is sampled at 2000 points of it: e is its lower end when H is an integer there
%   (within 1e-9), else the zero of H(e) − k by fzero in the first sample interval where H
%   crosses an integer k; |H − k| <= 1e-9 is checked. A crossing back and forth between
%   two samples is not seen (the sampling is the method of the app).
%   g is a struct with the fields e [mm], alpha and beta [rad], y [mm], H and k (the
%   integer of H); every field is NaN, and e NaN, when no offset meets the rules.
%   e_top (computed only when asked for) is the largest offset that meets every rule but
%   e_min [mm], by the same sampling of the interval without e_min from its upper end:
%   its upper end when H is an integer there, else the zero of H − k in the last sample
%   interval where H crosses an integer k; NaN when no offset meets the rules. An e_min
%   above e_top leaves the pair no offset: gbd.arch.m3.run names the largest e_top of
%   such pairs as the largest offset its layout reaches.
%   An idler's tips pass the shafts at the centre distances, the gear the propeller shaft
%   at a2 and the pinion the input shaft at a1, whatever e is: gbd.arch.m3.run checks
%   them against the shaft diameters once the shafts are sized.

g = struct('e', NaN, 'alpha', NaN, 'beta', NaN, 'y', NaN, 'H', NaN, 'k', NaN);
[e, e_top] = deal(NaN);
y_m = max(da(2) + c_min * m(1), da(3) + c_min * m(2)) / 2;
if y_m >= min(a1, a2)
    return
end
x1 = sqrt(a1^2 - y_m^2);
x2 = sqrt(a2^2 - y_m^2);
if nargin < 8
    D_in = NaN;
end
lo = max([abs(x1 - x2), (max(da(1), D_in) + da(4)) / 2 + c_min * m(2), sqrt(abs(a1^2 - a2^2))]);   % NaN D_in: d_a1
hi = x1 + x2;
gg = gcd(z(2), z(3));
H = @(x) (z(2) / gg) * (z(3) + z(4)) * cornerAngle(a2, a1, x) / pi ...
    + (z(3) / gg) * (z(1) + z(2)) * cornerAngle(a1, a2, x) / pi;
if nargout > 2 && lo <= hi
    e_top = topOffset(H, lo, hi);
end
lo = max([lo, e_min]);                      % NaN e_min: none
if lo > hi
    return
end
E = linspace(lo, hi, 2000);
h = H(E);
if abs(h(1) - round(h(1))) <= 1e-9
    [e, k] = deal(lo, round(h(1)));
else
    f = floor(h);
    j = find(f(2:end) ~= f(1:end - 1), 1);
    if isempty(j)
        return
    end
    k = f(j) + (h(j + 1) > h(j));              % the integer crossed first
    e = fzero(@(x) H(x) - k, [E(j), E(j + 1)]);
    if abs(H(e) - k) > 1e-9
        e = NaN;
        return
    end
end
al = cornerAngle(a1, a2, e);
g = struct('e', e, 'alpha', al, 'beta', cornerAngle(a2, a1, e), 'y', a1 * sin(al), 'H', H(e), 'k', k);
end

function e = topOffset(H, lo, hi)
% The largest offset of [lo, hi] at which H is an integer, sampled as the smallest one
% but from the upper end; NaN when the samples see no integer crossed.
e = NaN;
E = linspace(lo, hi, 2000);
h = H(E);
if abs(h(end) - round(h(end))) <= 1e-9
    e = hi;
    return
end
f = floor(h);
j = find(f(2:end) ~= f(1:end - 1), 1, 'last');
if isempty(j)
    return
end
k = f(j + 1) + (h(j + 1) < h(j));              % the integer crossed last
x = fzero(@(x) H(x) - k, [E(j), E(j + 1)]);
if abs(H(x) - k) <= 1e-9
    e = x;
end
end

function x = cornerAngle(a, b, e)
% The angle of the triangle of sides a, b and e between a and e [rad] (law of cosines),
% the cosine kept within [-1, 1] against rounding at the ends.
x = acos(min(max((a^2 + e.^2 - b^2) ./ (2 * a * e), -1), 1));
end
