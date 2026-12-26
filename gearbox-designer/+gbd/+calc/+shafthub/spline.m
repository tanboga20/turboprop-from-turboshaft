function g = spline(m, z, root, es_v)
%SPLINE The geometry of an involute spline of 30° pressure angle.
%   g = gbd.calc.shafthub.spline(m, z, root, es_v) is the geometry of the spline of
%   module m [mm] and z teeth, its external (shaft) teeth with a flat root (root 'flat',
%   30P) or a fillet root ('fillet', 30R), and the fundamental deviation es_v [mm] of its
%   space width and tooth thickness (0 for the h position). By the relations of
%   ISO 4156-1:2021 (and DIN 5480, alike at 30°), all diameters [mm]:
%     D      pitch diameter, m z
%     D_b    base diameter, m z cos 30°
%     D_ee   major diameter of the external spline, m (z + 1)
%     D_ii   minor diameter of the internal spline, m (z - 1)
%     D_ie   minor diameter of the external spline (its largest value),
%            m (z - c) - es_v/tan 30°, c 1.5 for a flat root and 1.8 for a fillet root
%     D_ei   major diameter of the internal spline (its smallest value), m (z + c)
%     D_Fe   form diameter of the external spline (its largest value),
%            2 sqrt((D_b/2)^2 + (D/2 sin 30° - (0.6 m - es_v/(2 tan 30°))/sin 30°)^2);
%            the same relation for both roots
%     S      basic space width and tooth thickness on the pitch circle, pi m/2
%     h_w    working depth of the teeth, (D_ee - D_ii)/2 = m
%   The relations are those of ISO 4156-1:2021, Annex A.4 and A.5 (the worked
%   examples of a flat-root and a fillet-root external spline), D_ei that of its Table 1.
%   Error gbd:shafthub:root for a root other than 'flat' or 'fillet' (a programming
%   error: compute checks the choice first).

ALPHA = 30;                  % degrees, the pressure angle of the splines of this tool
switch root
    case 'flat'
        c = 1.5;
    case 'fillet'
        c = 1.8;
    otherwise
        error('gbd:shafthub:root', 'The root of a spline is ''flat'' or ''fillet''.');
end
D = m * z;
D_b = D * cosd(ALPHA);
D_ee = m * (z + 1);
D_ii = m * (z - 1);
D_ie = m * (z - c) - es_v / tand(ALPHA);
D_ei = m * (z + c);
D_Fe = 2 * sqrt((D_b / 2)^2 + (D / 2 * sind(ALPHA) - (0.6 * m - es_v / (2 * tand(ALPHA))) / sind(ALPHA))^2);
g = struct('D', D, 'D_b', D_b, 'D_ee', D_ee, 'D_ii', D_ii, 'D_ie', D_ie, 'D_ei', D_ei, 'D_Fe', D_Fe, ...
    'S', pi * m / 2, 'h_w', (D_ee - D_ii) / 2);
end
