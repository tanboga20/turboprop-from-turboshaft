function r = carrierBeams(c)
%CARRIERBEAMS Pin tilt of a planet carrier from beams: pins and posts between rigid plates.
%   r = gbd.calc.carrierfea.carrierBeams(c) for the carrier c of
%   gbd.calc.carrierfea.carrierFea [mm, N, MPa]. Plate B stands still, plate A turns about
%   the axis and stays parallel to it: every pin and every post is a beam with shear,
%   clamped in both plates, over the length L = b + 2 gap. Each end of a pin takes half of
%   the even load F, so plate A moves by
%     u_A = (F/2)/(k_pin + k_post),  k = 12 E I/(L³ (1 + Φ)),  Φ = 12 E I/(κ G A L²)
%   and the pin bends into the line ut over the face width. The tilt is that of
%   gbd.calc.carrierfea.carrierFea, so that the two compare alike: the slope of the straight
%   line fitted to ut by least squares, times b. The plates bend in truth and the pins' ends
%   turn with them, so this is the stiff side of the answer. The post counts as the
%   rectangle of its two sizes.
%   κ: 5/6 for the rectangular post, Cowper's value for the round pin with its bore
%   (shearFactor).
%
%   r has the fields k_pin, k_post [N/mm], u_A_um [µm], tilt_um [µm], and z_mm, ut_um, the
%   pin axis over the face width (position from its end at plate A, tangential displacement).

L = c.b + 2 * c.gap;
G = c.E / (2 * (1 + c.nu));
I = pi / 64 * (c.d_pin^4 - c.d_bore^4);
A = pi / 4 * (c.d_pin^2 - c.d_bore^2);
GA = shearFactor(c.d_bore / c.d_pin, c.nu) * G * A;
[r.k_pin, phi] = beam(c.E * I, GA, L);
r.k_post = 0;
if c.post_w > 0 && c.post_t > 0
    r.k_post = beam(c.E * c.post_t * c.post_w^3 / 12, 5 / 6 * G * c.post_t * c.post_w, L);
end
u = c.F / 2 / (r.k_pin + r.k_post);
r.u_A_um = 1000 * u;
% the deflection line of a beam clamped at both ends, x from plate B: the shift u of the end
% at plate A and the even load
r.z_mm = linspace(0, c.b, 101);
x = 1 - (c.gap + r.z_mm) / L;
w = c.F / L;
r.ut_um = 1000 * (u * (3 * x.^2 - 2 * x.^3 + phi * x) / (1 + phi) ...
    + w * L^4 * x.^2 .* (1 - x).^2 / (24 * c.E * I) + w * L^2 * x .* (1 - x) / (2 * GA));
z = r.z_mm - c.b / 2;                       % the slope of the fitted line, times b
r.tilt_um = abs(z * r.ut_um.') / (z * z.') * c.b;
end

function [k, phi] = beam(EI, GA, L)
% The force that shifts one clamped end of a beam by 1 mm against the other [N/mm].
phi = 12 * EI / (GA * L^2);
k = 12 * EI / (L^3 * (1 + phi));
end

function kappa = shearFactor(m, nu)
% The shear correction of a round section with a bore of m times its diameter by Cowper
% (J. Appl. Mech. 33, 1966), as given by the article "Timoshenko-Ehrenfest beam theory" of
% Wikipedia: 0.89 without a bore, 0.53 for a thin wall (nu = 0.3).
kappa = 6 * (1 + nu) * (1 + m^2)^2 / ((7 + 6 * nu) * (1 + m^2)^2 + (20 + 12 * nu) * m^2);
end
