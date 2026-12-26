function B = textBoxes(M, lang)
%TEXTBOXES The places of a drawing where a text stands, which a hatch leaves free.
%   B = gbd.sketch.geom.textBoxes(M, lang) has a row [x0 y0 x1 y1] [mm of the drawing] for
%   each text, dimension and leader of M in the language lang, with a margin of a quarter of
%   the height of the letters (assumption of the app). Empty when M has no hatch, for then
%   nobody needs them.

B = zeros(0, 4);
type = {M.entities.type};
if ~any(strcmp(type, 'hatch'))
    return
end
for e = M.entities(ismember(type, {'text', 'dim', 'leader', 'gdt', 'datum', 'surface'}))
    p = gbd.sketch.prims(M, e, lang);
    for q = p(strcmp({p.type}, 'text'))
        B(end + 1, :) = gbd.sketch.geom.bounds(q) + q.h / 4 * [-1 0 1 0]; %#ok<AGROW>
    end
end
end
