function [jwt, jbn] = backlash(G, Asn1, Asn2, Aa)
%BACKLASH Circumferential and normal backlash of the pair G (gbd.calc.gearpair.geometry)
%   with the tooth thickness deviations Asn1, Asn2 (normal plane, reference circle) at the
%   working centre distance G.aw + Aa [mm].
%   ISO 21771-2:2025, 13.3: the working pitch diameters and pressure angle at that centre
%   distance ((215)-(218)), the tooth thicknesses moved to the working pitch circles
%   ((219)-(222); the ring's tooth thickens away from its axis, its sign reversed) and
%   j_wt = pi d_w1/z1 - s_wt1 - s_wt2 ((223)-(226)); j_bn = j_wt cos(alpha_wt)
%   cos(beta_b) (ISO 21771-1:2024, (124), (126)). The normal tooth thicknesses are
%   s_n = m_n (pi/2 + 2 x tan(alpha_n)) + A_sn (ISO 21771-1:2024, (54)), the ring's x2
%   taken with the sign of ISO 21771. So a shift sum other than the one a_w takes (with a
%   given a_w) counts as thicker or thinner teeth, and the larger centre distance lowers
%   the backlash of an internal pair (13.3, Note 3). NaN where the centre distance has no
%   working pressure angle; a backlash within 1e-12 mm of zero is zero (the rounding of
%   the involute functions).
s = 1 - 2 * G.internal;
jwt = NaN;
jbn = NaN;
c = G.a * cos(G.alpha_t) / (G.aw + Aa);
if ~(c > 0 && c < 1)
    return
end
alpha_wt = acos(c);
inv = @(x) tan(x) - x;
alpha_n = atan(tan(G.alpha_t) * cos(G.beta));
dw1 = G.db1 / cos(alpha_wt);
dw2 = G.db2 / cos(alpha_wt);
sn1 = G.mn * (pi / 2 + 2 * G.x1 * tan(alpha_n)) + Asn1;
sn2 = G.mn * (pi / 2 + 2 * s * G.x2 * tan(alpha_n)) + Asn2;
swt1 = dw1 * (sn1 / (G.z1 * G.mn) + inv(G.alpha_t) - inv(alpha_wt));
swt2 = dw2 * (sn2 / (G.z2 * G.mn) + s * (inv(G.alpha_t) - inv(alpha_wt)));
jwt = pi * dw1 / G.z1 - swt1 - swt2;
if abs(jwt) < 1e-12
    jwt = 0;
end
jbn = jwt * cos(alpha_wt) * cos(G.beta_b);
end
