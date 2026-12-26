function name = layerName(text)
%LAYERNAME The name of a layer from what a user typed: 'Göbek 1' is GOBEK_1.
%   name = gbd.sketch.layerName(text) has capital letters A-Z, digits, '$', '_' and '-', at
%   most 31 of them, as a DXF file of Release 12 takes it; a name that is one already
%   stays, '' for a blank text.

name = strtrim(char(text));
if isempty(regexp(name, '^[A-Z0-9$_-]{1,31}$', 'once'))
    name = upper(strrep(gbd.cad.asciiName(name), '.', '_'));
    name = name(1:min(end, 31));
end
end
