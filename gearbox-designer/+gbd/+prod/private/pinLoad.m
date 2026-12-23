function c = pinLoad(res, part)
%PINLOAD The contact of the rollers with a planet pin in the design it comes from.
%   c = pinLoad(res, part): [] without a design or for a pin it does not have; else the fields
%     plain   true when the planet turns on an oil film: there is no roller contact
%     p0      Hertz pressure of the most loaded roller at the limit torque and the overspeed
%             [MPa], NaN for a plain bearing
%     R, E    relative radius of roller and pin [mm] and the modulus of the pair [MPa]
%   The most loaded of the Z rollers carries 4.08 F/Z (line contact without clearance).
%   Source: earlier project, calc/manufacturing/mf_casedepth.m and mf_inputs.m; the loads
%   as in planet_bearing.m of the design.

c = [];
d = part.params(strcmp({part.params.name}, 'd')).value;
for s = reshape(gbd.arch.parts(res).planetary, 1, [])
    b = s.ref.brg;
    if abs(b.d_pin - d) > 1e-6
        continue
    end
    q = struct('plain', strcmp(s.bearing, 'plain'), 'p0', NaN, 'R', NaN, 'E', 206e3 / (2 * (1 - 0.3^2)));
    if ~q.plain
        F = hypot(b.F_gear * s.in.K_over, b.F_c * s.in.overspeed^2);
        q.R = b.D_w / 2 * d / 2 / (b.D_w / 2 + d / 2);
        q.p0 = sqrt(4.08 * F / b.Z * q.E / (pi * q.R * b.L_w));
    end
    if isempty(c) || q.p0 > c.p0
        c = q;
    end
end
end
