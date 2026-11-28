function applyPropeller(reg, id)
%APPLYPROPELLER Write a propeller library entry to the registry.
%   Sets D_prop_m, prop_mass_kg, prop_Ip_kgm2 and prop_blades with source
%   "kütüphane: <id> (<source>)". Error gbd:lib:unknown for an unknown id.
T = gbd.lib.propellers();
k = find(T.id == string(id), 1);
if isempty(k)
    error('gbd:lib:unknown', 'Bilinmeyen pervane: %s.', string(id));
end
src = sprintf('kütüphane: %s (%s)', T.id(k), T.source(k));
reg.set('D_prop_m', T.D_m(k), src);
reg.set('prop_mass_kg', T.mass_kg(k), src);
reg.set('prop_Ip_kgm2', T.Ip_kgm2(k), src);
reg.set('prop_blades', T.blades(k), src);
end
