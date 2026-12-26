function L = propSpan(in, width)
%PROPSPAN The distance between the two bearings of the propeller shaft [mm].
%   L = gbd.arch.layout.propSpan(in, width) with the sizing inputs in (prop_overhang
%   set) and the width [mm] of a part between the bearings, 0 when it is left out (a
%   carrier-driven shaft has none).
%   The least span holds the parts: half a roller bearing at each end, the four-point
%   bearing (gbd.arch.layout.bearingWidth, 1.2 times as wide), the part and a gap of 5 mm on
%   each side, an assumption of the app. A short span loads the bearings more: the reactions
%   to the propeller's weight and moments are those of gbd.arch.layout.propShaft,
%   F (1 + a/L) + M/L and F a/L + M/L. From the least span on, in steps of 5 mm, L is the
%   first span at which both rollers find a cylindrical roller bearing of the shaft's bore
%   in the catalogue (gbd.calc.bearing.catalog; the next smaller bore when it lacks that
%   one) with the dynamic and static ratings they need (bearing_req). When none does
%   up to 600 mm, L is 600 and the design warns of the bearings' capacity.

if nargin < 2
    width = 0;
end
a = in.prop_overhang;
[M_alt, M_lim] = gbd.arch.layout.propMoments(in);
sh = size_shaft(in.T_prop, M_alt, in.thrust, in.K_over * in.T_prop, M_lim, in.thrust, in.shaft_d0_prop, in);
d = in.shaft_d_max;
if ~isempty(sh)
    d = sh.d_o;
end
least = 5 * ceil((2.2 * gbd.arch.layout.bearingWidth(d) + 2 * 5 + width) / 5);
L = least:5:max(600, least);

F = in.m_prop * in.g;                               % propeller weight at 1 g [N]
life = gbd.arch.layout.steelRating(bearing_req('roller', [1, 1, 0], in.n_prop, 1, d, in), in).C_req;    % per N of load
C_req = life * (F * (1 + a ./ L) + in.M_1P * 1e3 ./ L);    % the outer bearing carries more
C0_req = in.s0_min * (in.nz_gyro * F * (1 + a ./ L) + gbd.arch.layout.limitMoment(in) * 1e3 ./ L);
T = gbd.calc.bearing.catalog();
T = T(T.type == "cyl_roller" & T.d <= d, {'d', 'C', 'C0'});
fits = false(size(L));
if height(T) > 0
    T = T(T.d == max(T.d), :);
    fits = any(T.C >= C_req & T.C0 >= C0_req, 1);
end
L = L(max([find(fits, 1), numel(L) * ~any(fits)]));
end
