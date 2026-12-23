function [t, exact] = flank(d, mn, b, A)
%FLANK The flank tolerances of a cylindrical gear by the relations of ISO 1328-1.
%   t = gbd.std.iso1328.flank(d, mn, b, A) for the reference diameter d [mm] (of a ring as a
%   positive number), the normal module mn [mm], the face width b [mm] and the flank
%   tolerance class A, a whole number from 1 (finest) to 11, has the fields [µm]
%     f_p    single pitch deviation, +-          F_p    total cumulative pitch deviation
%     f_fa   profile form deviation              f_Ha   profile slope deviation, +-
%     F_a    total profile deviation
%     f_fb   helix form deviation                f_Hb   helix slope deviation, +-
%     F_b    total helix deviation               F_r    run-out, 0.9 F_p
%   [t, exact] = ... also gives them before the rounding.
%
%   Class 5, each class further multiplies by sqrt(2):
%     f_p  = 0.001 d + 0.4 mn + 5                F_p  = 0.002 d + 0.55 sqrt(d) + 0.7 mn + 12
%     f_fa = 0.55 mn + 5                         f_Ha = 0.4 mn + 0.001 d + 4
%     f_fb = 0.07 sqrt(d) + 0.45 sqrt(b) + 4     f_Hb = 0.05 sqrt(d) + 0.35 sqrt(b) + 4
%     F_a  = sqrt(f_fa² + f_Ha²)                 F_b  = sqrt(f_fb² + f_Hb²)
%   Rounded to 0.1 µm below 5, to 0.5 µm from 5 to 10 and to 1 µm above 10, the totals from
%   their unrounded parts.
%   Sources, both read 2026-12-22: the relations and the rounding of ISO 1328-1:2013 as given
%   by https://www.appliedmechcalc.com/iso-1328-calculator.html, the rounding also by
%   A. Prestridge, arXiv 2611.33251, appendix D. The earlier project (gd_tolerances.m) has
%   the same relations, but rounds every value below 10 µm to 0.1 µm.
%   Range of the standard (its scope as BSI publishes it): d 5 to 15000 mm, mn 0.5 to 70 mm,
%   b 4 to 1200 mm. Error gbd:iso1328:range outside it, naming the quantity.

within(d, 5, 15000, 'reference diameter [mm]');
within(mn, 0.5, 70, 'normal module [mm]');
within(b, 4, 1200, 'face width [mm]');
within(A, 1, 11, 'tolerance class');
if A ~= round(A)
    error('gbd:iso1328:range', 'The tolerance class must be a whole number from 1 to 11.');
end
s = sqrt(2)^(A - 5);
x.f_p = (0.001 * d + 0.4 * mn + 5) * s;
x.F_p = (0.002 * d + 0.55 * sqrt(d) + 0.7 * mn + 12) * s;
x.f_fa = (0.55 * mn + 5) * s;
x.f_Ha = (0.4 * mn + 0.001 * d + 4) * s;
x.F_a = hypot(x.f_fa, x.f_Ha);
x.f_fb = (0.07 * sqrt(d) + 0.45 * sqrt(b) + 4) * s;
x.f_Hb = (0.05 * sqrt(d) + 0.35 * sqrt(b) + 4) * s;
x.F_b = hypot(x.f_fb, x.f_Hb);
x.F_r = 0.9 * x.F_p;
exact = x;
t = structfun(@rounded, x, 'UniformOutput', false);
end

function within(x, lo, hi, what)
if ~(isnumeric(x) && isscalar(x) && isreal(x) && x >= lo && x <= hi)
    error('gbd:iso1328:range', 'The %s must lie from %g to %g.', what, lo, hi);
end
end

function v = rounded(v)
step = 1;
if v < 5
    step = 0.1;
elseif v <= 10
    step = 0.5;
end
v = round(round(v / step) * step, 1);
end
