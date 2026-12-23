function [D, notes] = toDrawing(M, lang)
%TODRAWING A drawing as gbd.cad.dxf.write takes it.
%   [D, notes] = gbd.sketch.toDrawing(M, lang) has D.layers and D.entities, every layer
%   and entity of M, on hidden layers too, and D.ltscale, the scale of the line patterns for
%   the paper of M. Lengths are those of the drawing, 1:1. Lines, circles, arcs, polylines and
%   texts on the left end of their base line keep every number, so that gbd.sketch.readDxf
%   gives them back as they are. The file has no other kinds: a text with another anchor
%   starts at the left end of its base line, and dimensions, leaders, signs, points, hatches
%   and blocks become the lines, circles and texts they are drawn with (gbd.sketch.prims,
%   texts in lang, 'tr' or 'en'), so a text is as high as it looks beside the part. A drawing that is to be
%   edited again is saved with the project (gbd.sketch.encode), which loses nothing.
%   notes (gbd.sketch.refusal, 1xN) says what the file does not hold: such entities, with
%   their number, and phantom lines, which are written as centre lines.

TYPES = struct('continuous', 'CONTINUOUS', 'center', 'CENTER', 'hidden', 'DASHED', 'phantom', 'CENTER');
notes = gbd.sketch.refusal();
D.layers = struct('name', {M.layers.name}, 'color', {M.layers.color}, ...
    'ltype', cellfun(@(t) TYPES.(t), {M.layers.linetype}, 'UniformOutput', false));
if any(strcmp({M.layers.linetype}, 'phantom'))
    notes(end + 1) = gbd.sketch.refusal('dxf_phantom');
end
D.ltscale = 1 / M.paper.scale;
free = gbd.sketch.geom.textBoxes(M, lang);
parts = cell(1, numel(M.entities));
broken = 0;
for k = 1:numel(parts)
    e = M.entities(k);
    g = e.geom;
    switch e.type
        case 'line'
            parts{k} = made('LINE', e.layer, g.p, [], [], [], '', []);
        case 'circle'
            parts{k} = made('CIRCLE', e.layer, g.p, g.r, [], [], '', []);
        case 'arc'
            parts{k} = made('ARC', e.layer, g.p, g.r, g.a0, g.a1, '', []);
        case 'polyline'
            parts{k} = made('POLYLINE', e.layer, [g.p; g.p(1:double(g.closed), :)], [], [], [], '', []);
            if any(g.b)
                parts{k}.b = [g.b; g.b(1:double(g.closed))];
            end
        case 'text'
            parts{k} = drawn(gbd.sketch.prims(M, e, lang), e.layer);
        case 'block'
            inside = cell(1, 0);
            for f = gbd.sketch.geom.contents(M, e)
                inside{end + 1} = drawn(gbd.sketch.prims(M, f, lang, free), f.layer); %#ok<AGROW>
            end
            parts{k} = [inside{:}];
            broken = broken + 1;
        otherwise
            parts{k} = drawn(gbd.sketch.prims(M, e, lang, free), e.layer);
            broken = broken + 1;
    end
end
none = made('LINE', '0', [], [], [], [], '', []);
D.entities = [none([]), parts{:}];
if broken > 0
    notes(end + 1) = gbd.sketch.refusal('dxf_parts', broken);
end
end

function E = drawn(p, layer)
% Elements of a sheet as entities of the file.
E = cell(1, numel(p));
for k = 1:numel(p)
    q = p(k);
    switch q.type
        case 'line'
            E{k} = made('LINE', layer, q.p, [], [], [], '', []);
        case 'circle'
            E{k} = made('CIRCLE', layer, q.p, q.r, [], [], '', []);
        case 'arc'
            E{k} = made('ARC', layer, q.p, q.r, q.a0, q.a1, '', []);
        case 'text'
            E{k} = made('TEXT', layer, gbd.sketch.geom.baseLine(q), [], [], [], q.text, q.h);
            if sum(q.a0) ~= 0
                E{k}.a0 = q.a0;
            end
    end
end
E = [E{:}];
end

function e = made(type, layer, xy, r, a0, a1, text, h)
e = struct('type', type, 'layer', layer, 'xy', xy, 'r', r, 'a0', a0, 'a1', a1, 'text', text, 'h', h, 'b', []);
end
