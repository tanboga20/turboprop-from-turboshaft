function r = index(m, T_b, c)
%INDEX The scoring index of a gear mesh: the temperature the contact of its teeth reaches.
%   r = gbd.calc.film.index(m, T_b)
%   r = gbd.calc.film.index(m, T_b, c)
%     m     the mesh, as gbd.calc.film.path takes it, and Ra, the mean arithmetic roughness of
%           its flanks [µm]
%     T_b   temperature of the gears before they meet [°C]. The limits belong to the mean of
%           the oil's temperature at the inlet and at the outlet
%     c     the contact, gbd.calc.film.path(m), to save the time
%   r has the fields
%     ok      false for a pair without a path of contact; the others are then NaN
%     dT      the highest rise of the surface temperature on the path of contact [K]
%     T       the index, T_b + dT [°C]
%     k       the place of it, an index into c.s; path the rise at every place [K]
%     mu      the friction in it: 0.06 times rough
%     rough   the factor for the roughness, 50/(50 - S), at most 3, S the rms roughness in
%             microinches (1.11 Ra)
%     Z       the factor of the geometry at the place k [mm^0.25]
%     risk    share of the aircraft gears with this index that scored in the survey [-]
%   Relation (AGMA 217.01, 1965, as P. Lynwander writes it, there in pounds, inches and °F):
%     dT = 0.0160 (X F_t/b_e)^0.75 50/(50 - S) Z sqrt(n1)
%     Z = |sqrt(r1) - sqrt(r2 z1/z2)| / (cos(alpha_wt)^0.75 rho^0.25)
%   for steel gears, lengths in mm, forces in N, n1 in rpm. Its friction is held at 0.06
%   whatever the speed. Measured friction is lower, by about half to two thirds above 40 m/s
%   (Vorgerd et al. 2021), but the limits were found with 0.06 and hold only for it: with a
%   lower friction in the index the same gears would score at a lower index.
%   Limits: up to 276 °F (136 °C) a low, up to 338 °F (170 °C) a medium, above it a high risk.
%   They come from a survey of aircraft gears of AISI 9310 with MIL-L-7808 or MIL-L-23699 oil.
%   risk is the normal distribution through 5 % at the first and 30 % at the second, as read in
%   Fig. 5 of the article.
%   The same friction in Blok's formula of the later AGMA 2001-B88 (gbd.therm.flash) gives a
%   rise 1.23 times this one: it must not be compared with these limits.
%   Sources: P. Lynwander, Gear Technology, May/June 1985, p. 9 to 14; J. Vorgerd, P. Tenberge,
%   M. Joop, Forsch. Ingenieurwes. 86 (2022) 513-520, https://doi.org/10.1007/s10010-021-00527-1.

if nargin < 3
    c = gbd.calc.film.path(m);
end
r = struct('ok', c.ok, 'dT', NaN, 'T', NaN, 'k', NaN, 'path', [], 'mu', NaN, 'rough', NaN, 'Z', NaN, 'risk', NaN);
S = 1.11 * m.Ra / 0.0254;                   % rms in microinches
r.rough = min(3, 50 / max(50 - S, eps));
r.mu = 0.06 * r.rough;
if ~c.ok
    return
end
LB_IN = 0.45359237 * 9.80665 / 25.4;        % 1 lb/in in N/mm
C = 0.0175 / 1.8 * LB_IN^-0.75 * 25.4^-0.25;
Z = abs(sqrt(c.r1) - sqrt(c.r2 * m.z1 / m.z2)) ./ (cos(c.G.alpha_wt)^0.75 * c.rho.^0.25);
r.path = C * c.w.^0.75 * r.rough .* Z * sqrt(abs(m.n1));
[r.dT, r.k] = max(r.path);
r.T = T_b + r.dT;
r.Z = Z(r.k);
low = (276 - 32) / 1.8;
high = (338 - 32) / 1.8;
z = @(p) sqrt(2) * erfinv(2 * p - 1);
sd = (high - low) / (z(0.30) - z(0.05));
r.risk = erfc(-(r.T - low - z(0.95) * sd) / (sd * sqrt(2))) / 2;
end
