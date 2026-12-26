function [dNa, gFf, dMade] = ringClearTip(G, m)
%RINGCLEARTIP The ring's least tip diameter clear of the planet's root fillet [mm].
%   [dNa, gFf] = ringClearTip(G) for the planet-ring pair of geometry G
%   (gbd.calc.gearpair.geometry): gFf the root form point of the planet on the line of
%   action, from its base tangent point (0 for an undercut planet) [mm], and dNa the
%   ring's tip diameter that meets it exactly, sqrt((2 (a sin alpha_wt + g_Ff))² +
%   d_b,r²) (ISO 21771-1:2024, (79), (82), (89), (256)).
%   [dNa, gFf, dMade] = ringClearTip(G, m), m the module [mm], gives beside them the tip
%   diameter with the margin a ring is made with: its contact on the planet's flank starts
%   on a radius 0.025 m above the root form circle (Colbourne, The Geometric Design of
%   Internal Gear Pairs, Gear Technology, May/June 1990, p. 29, (12)). The margin lies on
%   the planet, so that the tip diameter itself changes by more than twice that.

gFf = 0;
if isfinite(G.dFf1)
    gFf = sqrt(max(G.dFf1^2 - G.db1^2, 0)) / 2;
end
tip = @(g) sqrt((2 * (G.aw * sin(G.alpha_wt) + g))^2 + G.db2^2);
dNa = tip(gFf);
if nargin > 1
    rb = G.db1 / 2;
    dMade = tip(sqrt((hypot(rb, gFf) + 0.025 * m)^2 - rb^2));
end
end
