function T = ringHeat(d, class)
%RINGHEAT How warm a bearing must be for its inner ring to slide onto a shaft.
%   T = gbd.maint.ringHeat(d, class) [°C, in steps of 5], d the diameter of the seat [mm] and
%   class its tolerance class. Heated, the ring opens by alpha d (T - 20). It must open by the
%   tightest interference, the thickest shaft in the tightest ring (tolerance P5), and by
%   0.0005 d more, so that it slides without force: assumption of the app. At least 100 °C, 80 K
%   above the shaft: Schaeffler, TPI 200, p. 7, where 80 to 120 K are enough for a tight fit.
%   The same page: a bearing is never heated above 120 °C. The caller compares.

ring = gbd.calc.fits.ring(d, 'bore', 'P5');
[upper, ~] = gbd.std.iso286.limits(d, class);
alpha = gbd.therm.material('bearing_steel').alpha;
T = max(100, 5 * ceil((20 + ((upper - ring.lower) / 1000 + d / 2000) / (alpha * d)) / 5));
end
