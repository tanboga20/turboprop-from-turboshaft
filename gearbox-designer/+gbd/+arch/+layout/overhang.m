function a = overhang(in, cg)
%OVERHANG From the outer bearing of the propeller shaft to the propeller's centre of gravity [mm].
%   a = gbd.arch.layout.overhang(in, cg) with the legacy-form inputs in and the distance cg
%   [mm] from the propeller flange to the propeller's centre of gravity (0 when it is not
%   known: a is then the gearbox's own part only).
%   a = B/2 + 1.2 B + 5 + 20 + cg: half the outer roller bearing, the four-point bearing
%   beside it (gbd.arch.layout.bearingWidth), a gap of 5 mm, an assumption of the app, and
%   the 20 mm of the flange in the rough mass model (legacy rgb_mass). The bore is that of
%   the shaft these loads ask for: a longer overhang bends it more, so the two are found
%   together, from the shaft in torsion alone on. Rounded up to a whole millimetre.

d = in.shaft_d0_prop;
for k = 1:20
    a = ceil(1.7 * gbd.arch.layout.bearingWidth(d) + 5 + 20 + cg);
    in.prop_overhang = a;
    [M_alt, M_lim] = gbd.arch.layout.propMoments(in);
    sh = size_shaft(in.T_prop, M_alt, in.thrust, in.K_over * in.T_prop, M_lim, in.thrust, d, in);
    if isempty(sh) || sh.d_o == d
        break
    end
    d = sh.d_o;
end
end
