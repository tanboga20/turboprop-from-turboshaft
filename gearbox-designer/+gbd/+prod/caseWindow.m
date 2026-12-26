function [lo, hi, opt, deep] = caseWindow(process, mn)
%CASEWINDOW The case depth a gear tooth asks for, from its module.
%   [lo, hi, opt, deep] = gbd.prod.caseWindow(process, mn): the least and the largest depth of the
%   hard layer on the flank [mm], after grinding, for the normal module mn [mm]:
%     'carburize'  depth to 550 HV. lo = 0.2835 mn^0.7016 keeps the flank from pitting,
%                  hi = the least of 0.4730 mn^0.6198 (the upper line for precision gears),
%                  0.4 mn and 6 mm. opt is the depth the flank carries most with,
%                  0.15 mn for modules 2 to 10, 0.083 mn + 0.67 above 10 to 40, else NaN
%     'nitride'    0.1 to 0.6 mm whatever the module, opt NaN. The depth is measured to
%                  400 HV; above 0.6 mm it is called deep nitriding (0.8 to 1.0 mm)
%   deep is the depth deep nitriding reaches, only for a tooth whose load asks for it: 1.0 mm on
%   the tested gears of module 5, so 0.2 mn and at most 1.0 mm, never less than hi. That it
%   shrinks with the module is an assumption of the app. NaN for carburizing.
%   NaN for another process and for a module that is no positive number.
%   Sources: R. Errichello, A. Milburn, Gear Technology, January/February 2020, pp. 60-63
%   (MAAG lines, limits and optimum of ISO 6336-5 as given there); S. Sitzmann et al.,
%   Forsch. Ingenieurwes. 86 (2022) 649-659, sections 2 and 3.2.3 (nitriding), Tables 1 to 3
%   (deep nitriding: 0.98 mm on 32CDV13, 130 h and 15 h, at the root as strong as grade ME).

[lo, hi, opt, deep] = deal(NaN);
if ~(isscalar(mn) && isfinite(mn) && mn > 0)
    return
end
switch process
    case 'carburize'
        lo = 0.2835 * mn^0.7016;
        hi = min([0.4730 * mn^0.6198, 0.4 * mn, 6]);
        if mn >= 2 && mn <= 10
            opt = 0.15 * mn;
        elseif mn > 10 && mn <= 40
            opt = 0.083 * mn + 0.67;
        end
    case 'nitride'
        lo = 0.1;
        hi = 0.6;
        deep = max(hi, min(0.2 * mn, 1.0));
end
end
