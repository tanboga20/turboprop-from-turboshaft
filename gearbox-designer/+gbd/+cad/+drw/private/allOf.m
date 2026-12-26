function [p, turn, group, tags] = allOf(sheet, mm)
%ALLOF Everything a sheet shows as one list of elements, for the preview and its PDF file.
%   [p, turn, group, tags] = allOf(sheet, mm): sheet of gbd.cad.drawingPlan, mm the sizes of the
%   drawing rules (R.mm). p are elements of gbd.cad.drw.prim: sheet.prims, then the views
%   (viewPrims), then the dimensions with their texts (dimPrims). turn is the angle each is
%   written at [deg], 90 for a dimension read from the right. tags are the names of the
%   objects, 'prim:<k>', 'view:<name>' and 'dim:<id>'; group(k) says to which p(k) belongs.

p = {sheet.prims};
tags = compose('prim:%d', 1:numel(sheet.prims));
group = {1:numel(sheet.prims)};
turn = {zeros(1, numel(sheet.prims))};
for k = find(strcmp({sheet.prims.type}, 'text'))    % a text the user added may stand at an angle
    turn{1}(k) = sum(sheet.prims(k).a0);
end
for v = reshape(sheet.views, 1, [])
    join(['view:' v.name], gbd.cad.drw.viewPrims(v, mm), 0);
end
for d = reshape(sheet.dims, 1, [])
    [q, t] = gbd.cad.drw.dimPrims(d, mm);
    s = gbd.cad.drw.prim('text', t.at, t.text, t.h, 'cm', 'layer', 'dim', 'lw', mm.line_thin);
    join(['dim:' d.id], [q, s], [zeros(1, numel(q)), 90 * t.turned]);
end
p = [p{:}];
turn = [turn{:}];
group = [group{:}];

    function join(tag, q, a)
        tags{end + 1} = tag;
        p{end + 1} = q;
        group{end + 1} = repmat(numel(tags), 1, numel(q));
        turn{end + 1} = a .* ones(1, numel(q));
    end
end
