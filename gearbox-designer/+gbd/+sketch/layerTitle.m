function t = layerTitle(layer, lang)
%LAYERTITLE The name of a layer as a page shows it.
%   t = gbd.sketch.layerTitle(layer, lang), layer an element of the layers of a drawing: the
%   words of the dictionary for a layer of the app (Kesim, Ölçü, Yazı, Yardımcı, Tarama for
%   the hatches, and those of gbd.sketch.fromSheet,
%   the locked ones of a sheet that is edited, 'P-...', as those of the sheet), else its title,
%   and its name when it has none (a layer read from a file).

if startsWith(layer.name, 'P-')
    layer.name = layer.name(3:end);
    t = sprintf(gbd.ui.str('drwmodel_layer_sheet', lang), gbd.sketch.layerTitle(layer, lang));
elseif any(strcmp(layer.name, [gbd.sketch.fixedLayers(), {'TARAMA', 'INCE', 'PAFTA', 'CERCEVE'}]))
    t = gbd.ui.str(['drwmodel_layer_' lower(layer.name)], lang);
elseif ~isempty(layer.title)
    t = layer.title;
else
    t = layer.name;
end
end
