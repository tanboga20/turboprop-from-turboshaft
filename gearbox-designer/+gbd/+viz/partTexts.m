function s = partTexts(p, lang)
%PARTTEXTS The legend of a drawing: the text of each of its parts in a language.
%   s = gbd.viz.partTexts(p, lang)
%
%   p holds the parts of a drawing, as the draw of an architecture gives them
%   (gbd.arch.catalog): parts, the part ids in legend order, and counts, a struct of text
%   for a part that names a count (such as counts.planet = '5'). s is a 1xn cell row
%   holding, for each part, the dictionary row fig_<part> in lang, 'tr' or 'en'
%   (data/strings, gbd.ui.str), its %s filled from counts.<part>. The legend of the
%   3-D view of the app (GearboxDesigner) and that of its figure (gbd.report.figures,
%   gearbox_3d.png) are these texts.
%   Errors: gbd:ui:lang for another language, gbd:ui:str for a part without its row.

s = cell(1, numel(p.parts));
for k = 1:numel(p.parts)
    s{k} = gbd.ui.str(['fig_' p.parts{k}], lang);
    if contains(s{k}, '%s')
        s{k} = sprintf(s{k}, p.counts.(p.parts{k}));
    end
end
end
