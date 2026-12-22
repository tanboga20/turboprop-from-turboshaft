function t = gearRunout(d, mn, class)
%GEARRUNOUT The run-out tolerance of the teeth of a cylindrical gear.
%   t = gbd.cad.drw.gearRunout(d, mn, class) [mm] for the reference diameter d [mm], the
%   normal module mn [mm] and the flank tolerance class of ISO 1328-1 (1 to 11):
%     F_pT = (0.002 d + 0.55 sqrt(d) + 0.7 mn + 12) sqrt(2)^(class - 5)   [µm]
%     F_rT = 0.9 F_pT, rounded to 0.1 µm below 5, to 0.5 µm up to 10 and to 1 µm above
%   ISO 1328-1:2013 as given by https://www.appliedmechcalc.com/iso-1328-calculator.html
%   (read 2026-12-22); the earlier T700 study uses the same relation. A ring takes its
%   reference diameter as a positive number.
%   Error gbd:drw:gearRunout for a size not above zero or a class outside 1 to 11.

if ~(d > 0 && isfinite(d) && mn > 0 && isfinite(mn) && any(class == 1:11))
    error('gbd:drw:gearRunout', 'The run-out needs d and mn above zero and a class from 1 to 11.');
end
t = 0.9 * (0.002 * d + 0.55 * sqrt(d) + 0.7 * mn + 12) * sqrt(2)^(class - 5);
step = 1;
if t < 5
    step = 0.1;
elseif t <= 10
    step = 0.5;
end
t = round(t / step) * step / 1000;
end
