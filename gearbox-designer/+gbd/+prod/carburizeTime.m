function t_h = carburizeTime(x_mm, T_K, Cs, C0)
%CARBURIZETIME The time in the carburizing furnace for a case depth.
%   t_h = gbd.prod.carburizeTime(x_mm, T_K, Cs, C0): hours at the temperature T_K [K] until
%   the steel holds 0.40 % carbon at the depth x_mm [mm]. Cs is the carbon of the surface,
%   C0 that of the steel before [%]. Heating up, hardening and tempering are not in it.
%   The inverse is gbd.prod.carburizeDepth; the relation, its range and its source are
%   there. NaN outside the range.

k = gbd.prod.carburizeDepth(1, T_K, Cs, C0);          % depth after one hour; it grows with sqrt(t)
t_h = (x_mm / k).^2;
end
