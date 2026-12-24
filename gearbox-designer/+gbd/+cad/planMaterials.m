function [M, of] = planMaterials(P)
%PLANMATERIALS The materials of a part plan, each once.
%   [M, of] = gbd.cad.planMaterials(P): M a row of gbd.cad.partMaterial structs in the order
%   the parts need them, of(k) the place in M of the material of part k, 0 for a part without
%   one. P is a numbered plan, as made or as jsondecode gives it back.

parts = listOf(P.parts);
all = cellfun(@gbd.cad.partMaterial, parts, 'UniformOutput', false);
has = ~cellfun(@isempty, all);
all = all(has);
[~, first, at] = unique(cellfun(@(m) m.name, all, 'UniformOutput', false), 'stable');
M = [all{first}];
of = zeros(1, numel(has));
of(has) = at;
end
