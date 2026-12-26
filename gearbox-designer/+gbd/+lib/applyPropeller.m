function applyPropeller(reg, id, T)
%APPLYPROPELLER Write a propeller library entry to the registry.
%   gbd.lib.applyPropeller(reg, id) sets D_prop_m, prop_mass_kg, prop_Ip_kgm2,
%   prop_blades, prop_chord_mm and prop_cg_mm from the entry id of the propeller library
%   (gbd.lib.propellers), with the source "kütüphane: <id> (<source>)". An empty cell resets
%   its parameter to where a new registry starts it, as gbd.lib.applyEngine does, so no value
%   of an earlier choice stays in force: these inputs have no default and become unfilled
%   ([], source '') or, the optional ones, not given.
%   gbd.lib.applyPropeller(reg, id, T) takes the entry from the table T instead, a table of
%   the form gbd.lib.propellers returns (tests).
%   Error gbd:lib:unknown for an unknown id.
if nargin < 3
    T = gbd.lib.propellers();
end
k = find(T.id == string(id), 1);
if isempty(k)
    error('gbd:lib:unknown', 'Bilinmeyen pervane: %s.', string(id));
end
src = sprintf('kütüphane: %s (%s)', T.id(k), T.source(k));
defs = gbd.params.definitions();
columns = {'D_prop_m', 'D_m'; 'prop_mass_kg', 'mass_kg'; 'prop_Ip_kgm2', 'Ip_kgm2'; ...
    'prop_blades', 'blades'; 'prop_chord_mm', 'chord_mm'; 'prop_cg_mm', 'cg_mm'};   % parameter, column
for j = 1:size(columns, 1)
    v = T.(columns{j, 2})(k);
    if isnan(v)
        resetInput(reg, defs(strcmp({defs.id}, columns{j, 1})));
    else
        reg.set(columns{j, 1}, v, src);
    end
end
end
