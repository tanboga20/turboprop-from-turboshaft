function t = materialName(part, lang)
%MATERIALNAME The material of a part in words: its grade and what kind of steel that is.
%   t = gbd.cad.materialName(part, lang): 'AISI 4340, ıslah çeliği' for a shaft. part a part of
%   the plan (gbd.cad.partPlan), lang 'tr' or 'en'. The grade is that of gbd.cad.partMaterial,
%   the kind follows from its heat treatment in the catalogue (gbd.prod.grade): a carburizing, a
%   nitriding, a quenched and tempered or a bearing steel. A grade that is no steel or that the
%   catalogue does not have is named as gbd.cad.material names it; '–' for a part without a
%   material.

M = gbd.cad.partMaterial(part);
if isempty(M)
    t = '–';
    return
end
t = gbd.cad.material(part.material).(['name_' lang]);
T = gbd.prod.grade();
if ~any(T.id == string(M.grade))
    return
end
g = gbd.prod.grade(M.grade);
kind = g.heat_class;
if strcmp(kind, 'through') && g.core_HRC_lo >= 58                % as hard as a bearing ring
    kind = 'bearing';
end
if ismember(kind, {'carburize', 'nitride', 'through', 'bearing'})
    t = [g.name ', ' gbd.ui.str(['materials_kind_' kind], lang)];
end
end
