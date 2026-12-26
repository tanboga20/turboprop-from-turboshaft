function [p, w] = surfaceSymbol(Ra, x, y, h, lang)
%SURFACESYMBOL The surface texture symbol of a machined surface with its roughness.
%   [p, w] = gbd.cad.drw.surfaceSymbol(Ra, x, y, h, lang): the tip stands on the surface
%   at (x, y); Ra is the arithmetic mean roughness [µm], written 'Ra 0,8' in lang 'tr' and
%   'Ra 0.8' in 'en' (gbd.cad.drw.fmtValue) with letters of the height h; w is the width
%   of the symbol [mm]. p are elements of gbd.cad.drw.prim on the layer 'note'.
%
%   Two legs of unequal length at 60° to the surface, the bar for removal of material:
%   ISO 1302:1978, 3.1 and 3.2, as its public preview at iTeh Standards shows it
%   (cdn.standards.iteh.ai/samples/5882); the roughness under a line to the right of the
%   longer leg: Keyence, Surface texture symbols
%   (keyence.com/ss/products/microscope/roughness/line/roughness-symbols.jsp), both read
%   2026-12-22. The heights of the legs, 1.4 h and 3 h, are assumptions of the app: the
%   roughness fits under the line with room for a second row.

d = h / 10;
prim = @(varargin) gbd.cad.drw.prim(varargin{:}, 'layer', 'note', 'lw', d);
low = 1.4 * h;
high = 3 * h;
pad = 0.35 * h;
s = ['Ra ' gbd.cad.drw.fmtValue(Ra, lang)];
right = high / tand(60) + 2 * pad + gbd.cad.drw.textWidth(s, h);
p = [prim('line', [x y] + [-low / tand(60), low; 0 0; high / tand(60), high; right, high]), ...
    prim('line', [x y] + [-low / tand(60), low; low / tand(60), low]), ...
    prim('text', [x y] + [high / tand(60) + pad, high - 1.27 * h - d], s, h, 'lb')];
w = right + low / tand(60);
end
