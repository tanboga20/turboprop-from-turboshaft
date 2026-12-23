function r = lambda(m, T_b, oil, c)
%LAMBDA The thickness of the oil film between the teeth against their roughness.
%   r = gbd.calc.film.lambda(m, T_b, oil)
%   r = gbd.calc.film.lambda(m, T_b, oil, c)
%     m     the mesh, as gbd.calc.film.path takes it, and Ra, the mean arithmetic roughness of
%           its flanks [µm], alike on both
%     T_b   temperature of the teeth before they meet [°C]: that of the oil they carry in
%     oil   id of the oil (gbd.calc.shared.oil), 'mil23699' or 'mil7808'; or a struct with
%           eta [mPa·s] and alpha [1/GPa]
%     c     the contact, gbd.calc.film.path(m), to save the time
%   r has the fields
%     ok       false for a pair without a path of contact, no speed or an unknown oil
%     h        the smallest film on the path of contact [µm]; path the film at every place, k
%              the place of the smallest
%     sigma    roughness of the two flanks together, rms [µm]
%     lam      h/sigma [-]
%     eta      dynamic viscosity at T_b [mPa·s]
%     alpha    pressure-viscosity coefficient at T_b [1/GPa]
%   Relation (Dowson and Higginson, line contact, as P. Lynwander gives it):
%     h/rho = 2.65 (alpha E')^0.54 U^0.7/W^0.13, U = eta (v1 + v2)/(2 E' rho), W = w/(E' rho)
%     sigma = sqrt(2) 1.11 Ra
%   with E' = E/(1 - nu²), E = 206 GPa and nu = 0.3. The load w of W is that of the pair of
%   teeth in the transverse plane; where it is zero, at the very ends of the path with tip
%   relief, the film has no bound and is left out.
%   alpha of both oils falls in a straight line from 12.7e-5 in²/lb at 100 °F to 8.4e-5 at
%   300 °F (Fig. 6 of the article, read off; its example has 11.4e-5 at 160 °F).
%   The oil is taken at T_b on its way into the contact. At a high speed it heats up there and the
%   film gets thinner than this; the teeth, too, are hotter than the oil. The article leaves both out,
%   and so do the films and ratios it compares with.
%   Meaning: from about 4 the film keeps the teeth apart; between 1 and 4 the highest points
%   touch; below 1 the flanks carry on their highest points. Most aircraft gears of the survey
%   behind the article ran below 1, with films of 0.25 to 0.5 µm.
%   Source: P. Lynwander, Gear Technology, May/June 1985, p. 11 to 13.

if nargin < 4
    c = gbd.calc.film.path(m);
end
r = struct('ok', false, 'h', NaN, 'k', NaN, 'path', [], 'sigma', sqrt(2) * 1.11 * m.Ra, 'lam', NaN, 'eta', NaN, ...
    'alpha', NaN);
if isstruct(oil)
    [r.eta, r.alpha] = deal(oil.eta, oil.alpha);
else
    o = gbd.calc.shared.oil(oil, T_b);
    r.eta = o.eta;
    PSI = 6894.757;                         % Pa
    r.alpha = (12.7 - (1.8 * T_b + 32 - 100) * (12.7 - 8.4) / 200) * 1e-5 / PSI * 1e9;
end
if ~c.ok || ~(r.eta > 0) || ~(r.alpha > 0) || m.n1 == 0 || c.Ft == 0
    return
end
E = 206e9 / (1 - 0.3^2);
rho = c.rho / 1000;
U = r.eta * 1e-3 * (c.v1 + c.v2) ./ (2 * E * rho);
W = c.wn * 1000 ./ (E * rho);
r.path = 2.65 * (r.alpha * 1e-9 * E)^0.54 * U.^0.7 ./ W.^0.13 .* rho * 1e6;
r.path(c.w <= 0) = NaN;
[r.h, r.k] = min(r.path);
r.lam = r.h / r.sigma;
r.ok = isfinite(r.lam);
end
