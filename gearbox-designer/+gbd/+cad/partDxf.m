function partDxf(file, part, lang)
%PARTDXF The views of a part as a DXF drawing, 1:1 in mm.
%   gbd.cad.partDxf(file, part, lang): part of the part plan, lang 'tr' or 'en'. The
%   views of its drawing (gbd.cad.drw.viewsOf) stand side by side, the main section at the
%   origin with the axis of the part along X, without dimensions and symbols: an outline to
%   go on with in another program. For the teeth of a gear see gbd.cad.toothDxf. Layers:
%     KESIT     the cut faces of the main section, closed polylines; KESIT-B those of the others
%     GORUNUS   visible edges
%     INCE      thin lines
%     EKSEN     centre lines
%     METIN     the number and name of the part, and that the drawing is a preliminary one
%   The room between two views and the height of the letters are assumptions of the app for the
%   look only.

V = gbd.cad.drw.viewsOf(part);
b = gbd.cad.partBox(part);
size1 = max(b(4:6) - b(1:3));
gap = 0.15 * size1;
E = [];
right = -Inf;
low = Inf;
for v = V
    m = v.mask;
    x = 0;
    if isfinite(right)
        x = right + gap - min(m(:, 1));
    end
    e = viewEntities(v, [x 0], '');
    if ~v.main
        [e(strcmp({e.layer}, 'KESIT')).layer] = deal('KESIT-B');
    end
    E = [E, e]; %#ok<AGROW>
    right = x + max(m(:, 3));
    low = min(low, min(m(:, 2)));
end
h = 0.025 * size1;
t = {sprintf('%s  %s', part.partNo, part.(['name_' lang])), gbd.ui.str('cadexport_dxf_note', lang)};
for k = 1:2
    E(end + 1) = struct('type', 'TEXT', 'layer', 'METIN', 'xy', [b(3), low - (1 + 2 * k) * h], 'r', [], ...
        'a0', [], 'a1', [], 'text', t{k}, 'h', h); %#ok<AGROW>
end
D.layers = struct('name', {'KESIT', 'KESIT-B', 'GORUNUS', 'INCE', 'EKSEN', 'METIN'}, 'color', {3, 3, 7, 8, 1, 7}, ...
    'ltype', {'CONTINUOUS', 'CONTINUOUS', 'CONTINUOUS', 'CONTINUOUS', 'CENTER', 'CONTINUOUS'});
D.entities = E;
D.ltscale = size1 / 400;
gbd.cad.dxf.write(file, D);
end
