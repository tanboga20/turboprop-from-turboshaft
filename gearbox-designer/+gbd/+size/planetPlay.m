function S = planetPlay(D_or, dT, least)
%PLANETPLAY The clearance a roller planet bearing has to be ground to, from its size and its heat.
%   S = gbd.size.planetPlay(D_or, dT, least) is the smallest whole number of µm, not below least,
%   that is larger than what the heat takes away: alpha D_or dT. D_or is the raceway in the planet
%   [mm]. dT is how much warmer the pin and the rollers are than the planet in the worst operating
%   point, a cold start for example, as one difference of temperature over that raceway [K].
%   dT = gbd.size.planetPlay(D_or, needed) with two arguments is that difference for the clearance
%   needed [µm] which the temperature page finds (gbd.therm.play). A planet of another size at the
%   same temperatures loses clearance in proportion to its raceway. So the search can give each of
%   its designs its own clearance (gbd.size.hotPlanets, gbd.arch.stage.rollerCase). alpha is
%   12.5e-6 1/K, that of bearing steel (NSK, CAT. No. E728h), as in gbd.therm.play.

per_K = 1000 * 12.5e-6 * D_or;              % µm for each K
if nargin < 3
    S = dT ./ per_K;
    return
end
S = max(least, floor(per_K .* dT + 1e-9) + 1);
end
