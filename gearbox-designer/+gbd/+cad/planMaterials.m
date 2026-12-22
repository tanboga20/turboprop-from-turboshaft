function [M, of] = planMaterials(P)
%PLANMATERIALS The materials of a part plan, each once.
%   [M, of] = gbd.cad.planMaterials(P): M a row of gbd.cad.partMaterial structs in the order
%   the parts need them, of(k) the place in M of the material of part k. P is a numbered plan,
%   as made or as jsondecode gives it back.

parts = listOf(P.parts);
all = cellfun(@gbd.cad.partMaterial, parts, 'UniformOutput', false);
[~, first, of] = unique(cellfun(@(m) m.name, all, 'UniformOutput', false), 'stable');
M = [all{first}];
of = reshape(of, 1, []);
end
