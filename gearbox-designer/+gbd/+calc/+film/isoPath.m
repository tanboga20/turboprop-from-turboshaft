function P = isoPath(m, c)
%ISOPATH The contact of an external gear pair as ISO/TS 6336-4 and ISO/TS 6336-22 take it.
%   P = gbd.calc.film.isoPath(m)
%   P = gbd.calc.film.isoPath(m, c)
%     m    the mesh, as gbd.calc.film.path takes it, and K_rest, the product
%          K_A K_v K_Halpha K_Hbeta (1 when the field is not there); m.K is K_gamma
%     c    gbd.calc.film.path(m), to save the time
%   P has the fields
%     ok       false for a pair the two documents do not cover; why then names the cause:
%              'path' no path of contact, 'ring' an internal pair, 'contact' a transverse
%              contact ratio above 2 (method B)
%     name     the points A, AB, B, C, D, DE and E of the path of contact, the places 1 to 7 of
%              every list below; the places after them are a curve of 201 for the drawings
%     s        the place as a share of the path, 0 at A and 1 at E
%     rho      equivalent radius normal to the flanks, rho_red [mm]
%     v1, v2   speeds the two flanks roll at [m/s]
%     X        share of the load at the place, X_CP
%     p        Hertzian stress with the load factors, p_dyn [N/mm²]
%     Er       reduced modulus of elasticity [N/mm²]
%     Fbt      load in the plane of action, without factors [N]
%     K        all load factors, K_gamma K_rest
%   Relations (ISO/TS 6336-4:2019; ISO/TS 6336-22:2018 has the same):
%     p = Z_E sqrt(F_t X/(b rho cos(alpha_t))) sqrt(K)                    (15), (16)
%     E_r = E/(1 - nu²), Z_E = sqrt(E_r/(2 pi)); steel, E = 206000 N/mm², nu = 0.3
%   Load share X: without relief 1/3 to 2/3 where two pairs share the load, (27) to (29) for
%   class 7 or better, and 1/eps_alpha for an overlap ratio from 1.2, (50), both with the
%   buttressing at the ends of slanted lines, (43) to (49). With relief at both tips from 0 at
%   the ends, (30) to (32) and (51) to (53). In between, for overlap ratios from 0.8 to 1.2,
%   mixed in a straight line, (60).
%   gbd.calc.film.path has the shares of the scoring index, which belong to its limits.

if nargin < 2
    c = gbd.calc.film.path(m);
end
P = struct('ok', false, 'why', 'path', 'name', {{'A', 'AB', 'B', 'C', 'D', 'DE', 'E'}}, 's', [], 'rho', [], 'v1', [], ...
    'v2', [], 'X', [], 'p', [], 'Er', 206000 / (1 - 0.3^2), 'Fbt', NaN, 'K', NaN);
if m.internal
    P.why = 'ring';
    return
elseif ~c.ok
    return
end
G = c.G;
if G.eps_alpha > 2
    P.why = 'contact';
    return
end
r1 = c.r1(1);
ga = c.r1(end) - r1;                        % length of the path of contact
pet = ga / G.eps_alpha;
gB = ga - pet;
gC = G.db1 / 2 * tan(G.alpha_wt) - r1;
g = [0, gB / 2, gB, gC, pet, pet + gB / 2, ga, c.s * ga];
P.s = g / ga;
r1 = r1 + g;
r2 = G.aw * sin(G.alpha_wt) - r1;
P.rho = r1 .* r2 ./ (r1 + r2) / cos(G.beta_b);
w1 = abs(m.n1) * pi / 30000;
P.v1 = w1 * r1;
P.v2 = w1 * m.z1 / m.z2 * r2;

eb = G.eps_beta;
t = min(1, max(0, min(g, ga - g) / max(gB, eps)));  % 0 at the ends, 1 where one pair is alone
if m.relief
    spur = t;
    helical = min(1, 2 * t) * (1 / G.eps_alpha + (G.eps_alpha - 1) / (G.eps_alpha * (G.eps_alpha + 1)));
else
    spur = (1 + t) / 3;
    spur(t >= 1 - 1e-9) = 1;
    more = 0.3 * min(1, eb);
    helical = ones(size(g)) / G.eps_alpha;
    if more > 0
        X = 1 + more * max(0, 1 - min(g, ga - g) / (0.2 * sin(G.beta_b)));
        spur = spur .* X;
        helical = helical .* X;
    end
end
mix = min(1, max(0, (eb - 0.8) / 0.4));
P.X = (1 - mix) * spur + mix * helical;

P.K = m.K;
if isfield(m, 'K_rest')
    P.K = m.K * m.K_rest;
end
P.Fbt = 2000 * abs(m.T1) / G.db1;
P.p = sqrt(P.Er / (2 * pi) * P.Fbt * P.X * P.K ./ (m.b * P.rho));
P.ok = true;
P.why = '';
end
