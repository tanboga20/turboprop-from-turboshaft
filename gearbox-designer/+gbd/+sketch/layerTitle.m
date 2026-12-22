function t = layerTitle(layer, lang)
%LAYERTITLE The name of a layer as a page shows it.
%   t = gbd.sketch.layerTitle(layer, lang), layer an element of the layers of a drawing: the
%   words of the dictionary for a layer of the app (Kesim, Ölçü, Yazı, Yardımcı, Tarama for
%   the hatches, and those of gbd.sketch.fromSheet), else its title,
%   and its name when it has none (a layer read from a file).

if any(strcmp(layer.name, [gbd.sketch.fixedLayers(), {'TARAMA', 'INCE', 'PAFTA', 'CERCEVE'}]))
    t = gbd.ui.str(['drwmodel_layer_' lower(layer.name)], lang);
elseif ~isempty(layer.title)
    t = layer.title;
else
    t = layer.name;
end
end
