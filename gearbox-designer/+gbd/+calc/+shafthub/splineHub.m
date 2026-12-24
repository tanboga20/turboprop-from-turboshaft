function h = splineHub(T, g, L, D_hub)
%SPLINEHUB The stresses in a hub round the teeth of an involute spline.
%   h = gbd.calc.shafthub.splineHub(T, g, L, D_hub): the torque T [N m], the geometry g of
%   gbd.calc.shafthub.spline, the load-bearing length L and the outer diameter D_hub of the
%   hub [mm]. The teeth push the hub outwards, bend at their root, and the hub twists:
%     F_r      the radial part of the force on the 30° flanks, F_t tan 30°, F_t = 2000 T/D
%     p_r      F_r spread over the pitch cylinder, F_r/(pi D L) [MPa]
%     sigma_h  the hoop stress at the root diameter D_ei of the hub's teeth, that of a thick
%              cylinder under p_r: p_r (D_hub^2 + D_ei^2)/(D_hub^2 - D_ei^2)
%     sigma_b  the bending stress at the root of a tooth, 4000 T/(D^2 L Y): the beam of Lewis
%              with Y = 1.5 and half of the teeth carrying (C. H. Wink, M. Nakandakar, Influence of
%              Gear Loads on Spline Couplings, 2014)
%     sigma_t  their sum, which pulls the hub apart
%     tau_h    the torsion at the outside, 16000 T D_hub/(pi (D_hub^4 - D_ei^4))
%   The way is that of the bursting stress of splines after ANSI B92.1 (Autodesk Inventor 2026 help,
%   Involute Spline Calculation Formulas). Its hoop stress F_r/(2 pi L t_w) is the mean over
%   the wall t_w; the one here is the largest. Its term for the centrifugal force stays below
%   3 MPa at the speeds of these gearboxes and is left out. The page halves the teeth once
%   more by a factor K_s; the 4 in the formula holds that half already.
%   Diameters at or below D_ei give NaN. D_hub may be an array.

Y = 1.5;
p_r = 2000 * T / g.D * tand(30) / (pi * g.D * L);
ok = D_hub > g.D_ei;
D_hub(~ok) = NaN;
h.p_r = p_r;
h.sigma_h = p_r * (D_hub.^2 + g.D_ei^2) ./ (D_hub.^2 - g.D_ei^2);
h.sigma_b = 4000 * T / (g.D^2 * L * Y);
h.sigma_t = h.sigma_h + h.sigma_b;
h.tau_h = 16000 * T * D_hub ./ (pi * (D_hub.^4 - g.D_ei^4));
end
