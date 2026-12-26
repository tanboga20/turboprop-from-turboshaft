function c = trochoid(G)
%TROCHOID The tip clearance of an internal pair against trochoid interference [deg].
%   c = trochoid(G) for the internal pair of geometry G (gbd.calc.gearpair.geometry): the
%   angle the ring turns between its tip and the path of the pinion's tip as that tip
%   leaves mesh, below zero where the pinion's tip sweeps through the ring's tip (trochoid
%   or tip interference, likely at a small tooth difference). KHK Gear Technical
%   Reference, internal gears, in transverse quantities:
%     theta1 = acos((ra2^2 - ra1^2 - aw^2)/(2 aw ra1)) + inv(alpha_a1) - inv(alpha_wt)
%     theta2 = acos((aw^2 + ra2^2 - ra1^2)/(2 aw ra2))
%     c = theta1 z1/z2 + inv(alpha_wt) - inv(alpha_a2) - theta2, at least 0
%   with cos(alpha_a) = db/da. NaN where the pair has no working pressure angle, a tip
%   circle lies inside its base circle or the two tip circles do not cross.

c = NaN;
ra1 = G.da1 / 2;
ra2 = G.da2 / 2;
a = G.aw;
c1 = (ra2^2 - ra1^2 - a^2) / (2 * a * ra1);
c2 = (a^2 + ra2^2 - ra1^2) / (2 * a * ra2);
if ~(isfinite(G.alpha_wt) && G.da1 >= G.db1 && G.da2 >= G.db2 && abs(c1) <= 1 && abs(c2) <= 1)
    return
end
inv = @(x) tan(x) - x;
theta1 = acos(c1) + inv(acos(G.db1 / G.da1)) - inv(G.alpha_wt);
theta2 = acos(c2);
c = rad2deg(theta1 * G.z1 / G.z2 + inv(G.alpha_wt) - inv(acos(G.db2 / G.da2)) - theta2);
end
