function P_th = flatRatingCurve(P_c, T_c, h, Tvec)
%FLATRATINGCURVE The engine's thermodynamic power against the ambient temperature, for a plot.
%   P_th = gbd.phys.flatRatingCurve(P_c, T_c, h, Tvec) with the rated take-off power P_c
%   [kW], the corner temperature T_c [°C] (NaN takes 15 °C, ISA sea level), the pressure
%   altitude h [m] and the ambient temperatures Tvec [°C] gives
%   P_th = delta(h) P_c (1 - k (Tvec - T_c)) [kW], the size of Tvec, at least 0: the line of
%   gbd.phys.flatRating, not limited to P_c, so a plot shows where a rating meets it.

D = gbd.phys.flatRatingData();
if isnan(T_c)
    T_c = 15;
end
[~, ~, ~, p] = gbd.phys.isa(h);
P_th = p / D.p0 * P_c * (1 - D.k * (Tvec - T_c));
P_th(P_th < 0) = 0;
end
