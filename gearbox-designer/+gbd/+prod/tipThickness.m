function s_an = tipThickness(G)
%TIPTHICKNESS The thickness of a gear tooth at its tip.
%   s_an = gbd.prod.tipThickness(G): normal thickness on the tip circle [mm] of the gear G, a
%   struct with z, mn [mm], alpha_n and beta [deg], x, da [mm] and internal (the field gear of
%   a gbd.cad.newPart); below 0 for flanks that meet inside the tip circle.
%   The space between two teeth has the half-angle of gbd.cad.toothSpace at the tip, the rest
%   of the pitch is the tooth; s_an = s_at cos(beta_a), tan(beta_a) = tan(beta) da/d.

g = gbd.cad.gearData(G.z, G.mn, G.beta, G.alpha_n, G.x, G.internal, G.da);
s = 1 - 2 * g.internal;
inv = @(a) tan(a) - a;
phi = g.eta - s * (inv(g.alpha_t) - inv(acos(min(g.rb / g.ra, 1))));
s_an = 2 * g.ra * (pi / G.z - phi) * cos(atan(tand(G.beta) * g.ra / g.r));
end
