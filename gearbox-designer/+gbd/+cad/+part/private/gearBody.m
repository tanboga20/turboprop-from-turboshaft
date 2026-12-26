function p = gearBody(p, name, seg, cut)
%GEARBODY The revolved body of a part, its volume and its mass.
%   p = gearBody(p, name, seg, cut): seg the closed profile (r, z), its feature name (type
%   Shaft) put before those p has, cut [mm³] the volume the other features take away. The
%   volume is 2 pi rc A - cut (gbd.cad.profileArea), the mass that of the material times
%   p.fill.

p.profile = seg;
f = struct('name', name, 'type', 'Shaft', 'body', 'PartBody', 'count', 1, ...
    'args', struct('profile', seg));
p.features = [f, reshape(p.features, 1, [])];
[A, rc] = gbd.cad.profileArea(seg);
p.volume_mm3 = 2 * pi * rc * A - cut;
p.mass_kg = p.volume_mm3 * gbd.cad.material(p.material).rho * p.fill;
end
