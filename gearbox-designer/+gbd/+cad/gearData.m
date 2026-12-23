function g = gearData(z, mn, beta_deg, alphan_deg, x, internal, da)
%GEARDATA Radii and tooth space of a gear in the transverse plane.
%   g = gbd.cad.gearData(z, mn, beta_deg, alphan_deg, x, internal)
%   g = gbd.cad.gearData(..., da)   with the tip diameter da of the design [mm], for a
%                                   ring cut shorter (stage.dar) or the tip of a profile
%                                   shifted pair; [] for the formula below
%
%   Inputs: number of teeth z, normal module mn [mm], helix angle beta_deg and normal
%   pressure angle alphan_deg [deg], profile shift coefficient x, internal true for a
%   ring. A positive x of a ring enlarges its tip and root circles (the sign of
%   gbd.calc.gearpair.geometry).
%   Fields of g:
%     r, rb, ra, rf   radii of the pitch, base, tip and root circles [mm]
%     mt              transverse module [mm]
%     alpha_t         transverse pressure angle [rad]
%     eta             half-angle of a tooth space at the pitch circle [rad]
%     mn, internal    as given
%
%   Relations: mt = mn/cos(beta), tan(alpha_t) = tan(alpha_n)/cos(beta), r = z mt/2,
%   rb = r cos(alpha_t). External: ra = r + mn (1 + x), rf = r - mn (1.25 - x),
%   eta = pi/(2 z) - 2 x tan(alpha_n)/z. Internal: ra = r - mn (1 - x),
%   rf = r + mn (1.25 + x), eta = pi/(2 z) + 2 x tan(alpha_n)/z. No backlash.
%   Source: the gear geometry of the design (legacy gear_geometry, without profile shift)
%   and GearData of catlib.vbs of the earlier T700 study; root circle 1.25 mn from the
%   pitch circle as there.

beta = deg2rad(beta_deg);
tan_n = tan(deg2rad(alphan_deg));
s = 1 - 2 * logical(internal);             % 1 external, -1 internal
g.mt = mn / cos(beta);
g.alpha_t = atan(tan_n / cos(beta));
g.r = z * g.mt / 2;
g.rb = g.r * cos(g.alpha_t);
g.ra = g.r + s * mn * (1 + s * x);
g.rf = g.r - s * mn * (1.25 - s * x);
if nargin > 6 && ~isempty(da)
    g.ra = da / 2;
end
g.eta = (pi / 2 - s * 2 * x * tan_n) / z;
g.mn = mn;
g.internal = logical(internal);
end
