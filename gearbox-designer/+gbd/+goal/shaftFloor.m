function x = shaftFloor(code, in, u)
%SHAFTFLOOR The smallest shafts the tooth sets of an architecture can have, by torque alone.
%   x = gbd.goal.shaftFloor(code, in, u) for the ratios u (Kx1) of the first stages gives a
%   struct with d_in, the input shaft, and d_mid (Kx1), the intermediate shaft, or one of the
%   two idler shafts of M3, at the torque of its path [mm]: the first diameter of legacy
%   size_shaft without a bending moment and an axial force; Inf when none carries the torque.
%   prop is the mass of the propeller shaft with its flange and bearings, without the loads
%   of a gear on it (gbd.arch.layout.propShaft) [kg]; Inf without a diameter. e_min is 0, the
%   smallest axis offset asked for, which the search sets; d_prop [mm] is the diameter of that
%   propeller shaft and u the ratios given.

x = struct('d_in', diameter(in.T_PT, in), 'd_mid', NaN(size(u)), 'prop', Inf, 'd_prop', 0, 'e_min', 0, 'u', u);
paths = 1 + strcmp(code, 'M3');
if any(strcmp(code, {'M1', 'M2', 'M3'}))
    [own, ~, k] = unique(u);
    d = arrayfun(@(v) diameter(in.T_PT * v / paths, in), own);
    x.d_mid = reshape(d(k), size(u));
end
prop = gbd.arch.layout.propShaft(in);
if ~isempty(prop)
    d = prop.sh.d_o;
    x.d_prop = d;
    [~, shaft, flange] = gbd.arch.layout.propShaftMass(prop.sh, in);
    x.prop = shaft + flange + 3 * rgb_mass('bearing', in, d, 1) + rgb_mass('bearing', in, d, 1.2) ...
        - rgb_mass('bearing', in, d, 1);
end
end

function d = diameter(T, in)
sh = size_shaft(T, 0, 0, in.K_over * T, 0, 0, in.shaft_d0_stage1, in);
d = Inf;
if ~isempty(sh)
    d = sh.d_o;
end
end
