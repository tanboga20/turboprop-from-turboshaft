function F = fit(D, hole, shaft, dT)
%FIT The fit of a hole and a shaft: its largest and smallest clearance.
%   F = gbd.calc.fits.fit(D, hole, shaft, dT) for the nominal diameter D [mm]. hole and
%   shaft are each an ISO 286 tolerance class ('H7', 'g6'; gbd.std.iso286.limits) or the
%   pair [upper lower] of limit deviations [µm] (a bearing ring, gbd.calc.fits.ring).
%   dT is [] for both parts at 20 °C, or a struct with the fields T_hole, T_shaft [°C]
%   and alpha_hole, alpha_shaft (thermal expansion coefficients [1/K]). F has the fields
%     ES EI es ei      the limit deviations at 20 °C [µm]
%     P20max P20min    ES - ei and EI - es, the largest and smallest clearance at 20 °C,
%                      an interference negative [µm]
%     dP               1000 D (alpha_hole (T_hole - 20) - alpha_shaft (T_shaft - 20)), the
%                      change of the clearance with temperature [µm]
%     Pmax Pmin        the clearances at the temperatures of dT [µm]
%     kind             'clearance' (Pmin >= 0), 'interference' (Pmax <= 0) or
%                      'transition'
%   Sources: ISO 286-1:2010 (clearance, interference and the kinds of fit); Wikipedia,
%   "ISO 1" (reference temperature 20 °C); free linear expansion, each part at one
%   temperature. The parts are rigid: no pressure and no wall thickness enters.
%   A class ISO 286 does not define at D raises the errors of gbd.std.iso286.limits.

T_REF = 20;       % °C, the reference temperature of dimensional specification

[F.ES, F.EI] = band(D, hole);
[F.es, F.ei] = band(D, shaft);
F.P20max = F.ES - F.ei;
F.P20min = F.EI - F.es;
F.dP = 0;
if ~isempty(dT)
    F.dP = 1000 * D * (dT.alpha_hole * (dT.T_hole - T_REF) - dT.alpha_shaft * (dT.T_shaft - T_REF));
end
F.Pmax = F.P20max + F.dP;
F.Pmin = F.P20min + F.dP;
F.kind = gbd.calc.fits.kindOf(F.Pmax, F.Pmin);
end

function [upper, lower] = band(D, part)
% The limit deviations [µm] of a class, or the pair given.
if isnumeric(part)
    upper = part(1);
    lower = part(2);
else
    [upper, lower] = gbd.std.iso286.limits(D, part);
end
end
