function [dar, dNa, gFf] = ringTip(zp, zr, m, alpha_n)
%RINGTIP The tip diameter a ring gear is made with, clear of the root fillet of its planets.
%   [dar, dNa, gFf] = gbd.calc.planetary.ringTip(zp, zr, m, alpha_n)
%
%   zp and zr the teeth of a planet and of the ring, m [mm] the module and alpha_n [deg] the
%   pressure angle of a spur pair without profile shift. An unshifted ring with a full
%   addendum meets the root fillet of a planet the ISO 53 A rack cut, so its teeth are made
%   shorter. dNa [mm] is the tip diameter that meets the end of the planet's involute, gFf
%   [mm] the place of that end on the line of action (ISO 21771-1:2024, (79), (82), (89),
%   (256)). dar [mm] is the tip diameter whose contact starts 0.025 m above that end, on the
%   radius of the planet (Colbourne, Gear Technology, May/June 1990, (12)), rounded up to
%   0.01 mm, or the full addendum m (zr - 2) where that is larger.
%   The search of a design takes the full addendum; the ring of the part plan, its drawing
%   and its rating (gbd.calc.planetary.madeRing) take dar.

pair = struct('z1', zp, 'z2', zr, 'mn', m, 'alpha_n', alpha_n, 'beta', 0, 'b', m, ...
    'x1', 0, 'x2', 0, 'internal', true, 'haP', 1, 'hfP', 1.25, 'rhofP', 0.38, 'aw', [], ...
    'da1', [], 'da2', []);
[dNa, gFf, dMade] = ringClearTip(gbd.calc.gearpair.geometry(pair), m);
dar = max(m * (zr - 2), ceil(dMade * 100 - 1e-6) / 100);
end
