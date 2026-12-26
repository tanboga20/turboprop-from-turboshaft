function c = radialClearance(G)
%RADIALCLEARANCE The clearance of an internal pair put together radially [deg].
%   c = radialClearance(G) for the internal pair of geometry G
%   (gbd.calc.gearpair.geometry): the angle left on the ring between the tips when the
%   pinion is moved into the ring radially; below zero their tips catch (trimming
%   interference), so that the pair is assembled by an axial motion. KHK Gear Technical
%   Reference, internal gears, (4.11), (4.12), in transverse quantities:
%     theta1 = asin(sqrt((1 - (cos alpha_a1/cos alpha_a2)²)/(1 - (z1/z2)²)))
%     theta2 = asin(sqrt(((cos alpha_a2/cos alpha_a1)² - 1)/((z2/z1)² - 1)))
%     c = (theta1 + inv alpha_a1 - inv alpha_w) z1/z2 - (theta2 + inv alpha_a2 -
%         inv alpha_w)
%   -Inf when the pinion's tip circle is not smaller than the ring's: it cannot pass at
%   all. NaN where the pair has no working pressure angle, a tip circle lies inside its
%   base circle or the relation has no angle.

c = NaN;
if ~(isfinite(G.alpha_wt) && G.da1 >= G.db1 && G.da2 >= G.db2)
    return
end
if G.da1 >= G.da2
    c = -Inf;
    return
end
c1 = G.db1 / G.da1;
c2 = G.db2 / G.da2;
u = G.z1 / G.z2;
s1 = (1 - (c1 / c2)^2) / (1 - u^2);
s2 = ((c2 / c1)^2 - 1) / (1 / u^2 - 1);
if ~(s1 >= 0 && s1 <= 1 && s2 >= 0 && s2 <= 1)
    return
end
inv = @(x) tan(x) - x;
w = inv(G.alpha_wt);
c = rad2deg((asin(sqrt(s1)) + inv(acos(c1)) - w) * u - (asin(sqrt(s2)) + inv(acos(c2)) - w));
end
