function p = made(p, rows, faces, feats, volume)
%MADE A part of the oil system with its parameters, surfaces, features, volume and mass.
%   rows {name, value, unit, source}, faces {id, type, d, z0, z1, center}, feats {name, type,
%   args}, volume [mm³].

p.params = cell2struct(rows, {'name', 'value', 'unit', 'source'}, 2).';
p.surfaces = cell2struct(faces, {'id', 'type', 'd', 'z0', 'z1', 'center'}, 2).';
n = size(feats, 1);
p.features = cell2struct([feats(:, 1:2), repmat({'PartBody', 1}, n, 1), feats(:, 3)], ...
    {'name', 'type', 'body', 'count', 'args'}, 2).';
p.volume_mm3 = volume;
if ~isempty(p.material)
    p.mass_kg = volume * gbd.cad.material(p.material).rho * p.fill;
end
end
