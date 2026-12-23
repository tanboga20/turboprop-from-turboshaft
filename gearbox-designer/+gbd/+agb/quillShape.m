function [rows, cut, V] = quillShape(q, f)
%QUILLSHAPE The quill of an accessory step by step, for the drawing and for the mass.
%   [rows, cut, V] = gbd.agb.quillShape(q, f) for the quill q of gbd.agb.quill and the face f
%   of its pad (gbd.agb.padFace):
%     rows  cylinders [s0 s1 r] in mm; s runs from the end of the shaft of the box outwards.
%           The spline stands in the bore of the shaft, then come the bar, the shear neck in
%           front of the shaft and the end that enters the accessory. A spline is a cylinder
%           of its outer diameter
%     cut   [s0 s1], the shear neck
%     V     volume [mm3]
%   No standard gives the length in the accessory: 1.5 diameters of the bar, at least 15 mm,
%   are an assumption, as is the length of the neck: its diameter, at least 6 mm.

r_e = f.m * (f.z + 1) / 2;                  % outer radius of the spline
if isnan(f.z)
    r_e = f.hole.D_ei / 2 - 0.05;           % the square end of AND20005
end
bar = min(q.d_body / 2, r_e);
cut = [1, 1 + max(q.neck.d, 6)];
s = -f.quill.L + f.quill.spline;
rows = [-f.quill.L, s, r_e; s, cut(1), bar; cut, q.neck.d / 2; ...
    cut(2), cut(2) + max(1.5 * q.d_body, 15), bar];
if ~isnan(f.quill.pilot)                    % the land that centres it in the mouth of the bore
    a = -f.quill.L + f.quill.land;
    rows = [rows(:, 1), min(rows(:, 2), a), rows(:, 3); max(rows(:, 1), -0.5), rows(:, 2:3); ...
        a, -0.5, f.quill.pilot / 2];
end
rows = sortrows(rows(rows(:, 2) - rows(:, 1) > 1e-6, :));
V = pi * sum((rows(:, 2) - rows(:, 1)) .* rows(:, 3).^2);
end
