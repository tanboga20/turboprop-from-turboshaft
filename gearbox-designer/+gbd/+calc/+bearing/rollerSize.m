function b = rollerSize(d, D, C, C0)
%ROLLERSIZE The rollers inside a catalogue cylindrical roller bearing, estimated.
%   b = gbd.calc.bearing.rollerSize(d, D, C, C0) for bore d and outside diameter D [mm] and the
%   dynamic and static ratings C, C0 [N] of a single-row bearing gives the fields of
%   gbd.calc.bearing.sliceLife: D_pw, D_w, Z, L_w, C, load_on ('outer': the shaft turns under
%   a load that stands still). Makers do not publish the rollers, so three of them are
%   assumptions of the app:
%     D_pw = (d + D)/2, as the reference viscosity takes it
%     D_w = 0.275 (D - d). The raceways of the NU bearings of SKF lie there within 3 %
%           (NU 210: 59.5 and 81.5 mm, 11 mm between them; NU 308: 52 and 80 mm, 14 mm)
%     Z   = pi D_pw/(1.2 D_w), rounded down: room for a cage between the rollers
%   L_w follows from the published C0: C0 = 44 (1 - D_w/D_pw) Z L_w D_w (ISO 76:2006, (12)).

b.D_pw = (d + D) / 2;
b.D_w = 0.275 * (D - d);
b.Z = floor(pi * b.D_pw / (1.2 * b.D_w));
b.L_w = C0 / (44 * (1 - b.D_w / b.D_pw) * b.Z * b.D_w);
b.C = C;
b.load_on = 'outer';
end
