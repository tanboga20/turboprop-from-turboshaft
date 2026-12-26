function E = viewEntities(v, at, layer)
%VIEWENTITIES A view of a part as entities of gbd.cad.dxf.write.
%   E = viewEntities(v, at, layer): v of gbd.cad.drw.viewsOf, at [x y] where its origin goes.
%   layer '' puts the cut faces on KESIT, visible edges on GORUNUS, thin lines on INCE and
%   centre lines on EKSEN; another name puts all but the centre lines on that layer.

on = struct('visible', 'GORUNUS', 'thin', 'INCE', 'centre', 'EKSEN');
cut = 'KESIT';
if ~isempty(layer)
    [on.visible, on.thin, cut] = deal(layer);
end
E = struct('type', {}, 'layer', {}, 'xy', {}, 'r', {}, 'a0', {}, 'a1', {}, 'text', {}, 'h', {});
for k = 1:numel(v.hatch)
    p = v.hatch{k};
    if isempty(layer) && size(p, 1) > 2
        E(end + 1) = item('POLYLINE', cut, at + p([1:end, 1], :), [], [], []); %#ok<AGROW>
    end
end
for e = v.outline
    name = on.(e.style);
    switch e.type
        case 'line'
            if norm(diff(e.p)) > 1e-9
                E(end + 1) = item('LINE', name, at + e.p, [], [], []); %#ok<AGROW>
            end
        case 'circle'
            E(end + 1) = item('CIRCLE', name, at + e.p, e.r, [], []); %#ok<AGROW>
        case 'arc'
            E(end + 1) = item('ARC', name, at + e.p, e.r, e.a0, e.a1); %#ok<AGROW>
    end
end
end

function e = item(type, layer, xy, r, a0, a1)
e = struct('type', type, 'layer', layer, 'xy', xy, 'r', r, 'a0', a0, 'a1', a1, 'text', '', 'h', []);
end
