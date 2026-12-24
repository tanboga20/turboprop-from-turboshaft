function [fit, p_max] = pinFit(d, outer, bore, t, E, E_pin, warm, class)
%PINFIT The press fit that holds a planet pin in a plate of its carrier.
%   [fit, p_max] = gbd.calc.carrierfea.pinFit(d, outer, bore, t, E, E_pin): a pin of the diameter d with the bore
%   bore in a plate of the thickness t, whose metal around the hole counts up to the diameter outer [mm]. E and
%   E_pin are the moduli of plate and pin [MPa].
%   pinFit(..., warm): warm [µm] is what the heat of the running gearbox adds to the interference, less than 0 where
%   the plate expands more than the pin. The fit then is the looser one of cold and warm, and p_max the tighter one.
%   pinFit(..., warm, class): the tolerance class of the pin, such as 'x6' for a flexible one.
%   Without it the fit is the one the drawings give, H6/s6 (data/drawing/fits.csv, gbd.std.iso286.limits), and its pressure is that of
%   gbd.calc.shafthub.pressFit.
%     fit     for gbd.calc.carrierfea.carrierFrame: p, the pressure of the loosest pair with the smoothing of the
%             surfaces [MPa], and mu, the friction. Both are the lowest, so the pin leans as easily as it ever will
%     p_max   the pressure of the tightest pair without smoothing [MPa]
%   mu = 0.1 is an assumption of the app: less than the 0.14 of dry steel on steel (Springer Handbook of
%   Mechanical Engineering, 2nd ed. 2021, Table 15.39), because the hole may be coated.

if nargin < 7
    warm = 0;
end
if nargin < 8
    class = 's6';
end
[ES, EI] = gbd.std.iso286.limits(d, 'H6');
[es, ei] = gbd.std.iso286.limits(d, class);
p = struct('DF_mm', d, 'DAa_mm', outer, 'DIi_mm', bore, 'LF_mm', t, 'ES_um', ES, 'EI_um', EI, ...
    'es_um', es + max(0, warm), 'ei_um', ei + min(0, warm), 'RzA_um', 4, 'RzI_um', 4, 'smooth', 0, 'EA_MPa', E, 'EI_MPa', E_pin, 'nuA', 0.3, 'nuI', 0.3, ...
    'mu', 0.1, 'alphaA', 1e-5, 'clear_rel', 0.001);
f = gbd.calc.shafthub.pressFit(p);
p_max = f.p_max;
p.smooth = 0.4;
f = gbd.calc.shafthub.pressFit(p);
fit = struct('p', max(0, f.p_min), 'mu', p.mu);
end
