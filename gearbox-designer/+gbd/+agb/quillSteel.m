function m = quillSteel()
%QUILLSTEEL The steel of the accessory quills and the rules of their necks and splines.
%   m = gbd.agb.quillSteel() is a struct with the fields
%     su, sy        tensile and yield strength of AISI 4340 [MPa]
%     tau_u_ratio   shear strength over tensile strength [-]
%     k_shear       nominal breaking torque of a neck over the largest torque of its
%                   accessory [-]
%     k_fatigue     share of that torque a neck and a gear carry without end [-]
%     scatter       share by which the shear strength of a heat lot can differ [-]
%     tol           tolerance of the neck diameter, plus and minus [mm]
%     d_min, step   smallest neck that can be made and inspected, and the step of its
%                   diameter [mm]
%     Kfs, ripple   notch factor of the neck in torsion, and the alternating torque over
%                   the steady one [-]
%     ka, ke        surface factor (ground) and reliability factor (99.9 %) of the
%                   endurance limit [-]
%     p_all, K_phi  allowed flank pressure [MPa] and share of the teeth that carry [-] of a
%                   spline: the defaults of the shaft-hub calculator (gbd.calc.shafthub)
%     L_D           shortest and longest engagement of a spline over its pitch diameter [-]
%     k_spline      torque that breaks the shaft under a spline over the torque that breaks
%                   the neck, in the same bar [-]
%   Sources: the overload share 1.5 and the static torque of five times the rated one are
%   those of EASA TCDS IM.E.010, note 11. The rest but p_all and K_phi are assumptions of
%   the app: the steel, the neck and its scatter are those of the earlier T700 study
%   (ad_inputs.m of turboprop-from-turboshaft), which gives no test of them; L_D and
%   k_spline are chosen so that the teeth share the load and the neck breaks first.

m = struct('su', 1240, 'sy', 1100, 'tau_u_ratio', 0.67, 'k_shear', 4, 'k_fatigue', 1.5, ...
    'scatter', 0.10, 'tol', 0.02, 'd_min', 5, 'step', 0.1, 'Kfs', 1.3, 'ripple', 0.10, ...
    'ka', 1.38 * 1240^(-0.067), 'ke', 0.753, 'p_all', 120, 'K_phi', 0.75, 'L_D', [0.5 1.5], ...
    'k_spline', 1.25);
end
