function assemblyDxf(file, P, lang)
%ASSEMBLYDXF The section of the whole gearbox as a DXF drawing, 1:1 in mm.
%   gbd.cad.assemblyDxf(file, P, lang): P a numbered part plan with its layout, lang
%   'tr' or 'en'. The section runs through the propeller axis, along X with z = 0 at the rear
%   face of the housing, and through the axes above and below it. Every part is drawn by the
%   main section of its drawing (gbd.cad.drw.viewsOf) on a layer of its own, named after
%   its file, so that a part can be switched off or taken out in another program. Parts that
%   stand on a circle round the axis, as the planets, their pins and rollers, are drawn
%   once, turned into the plane, as is usual on assembly drawings. Lines behind another part
%   are not taken out. Bent tubes and the oil manifold are left out (gbd.cad.hasSection). Layer EKSEN has the centre lines, METIN the title.

E = [];
layers = struct('name', {'EKSEN', 'METIN'}, 'color', {1, 7}, 'ltype', {'CENTER', 'CONTINUOUS'});
size1 = 0;
low = 0;
for k = 1:numel(P.parts)
    p = P.parts(k);
    if ~gbd.cad.hasSection(p)
        continue
    end
    v = gbd.cad.drw.viewsOf(p);
    v = v(1);
    name = dxfLayer(p.file);
    layers(end + 1) = struct('name', name, 'color', 1 + mod(k, 6), 'ltype', 'CONTINUOUS'); %#ok<AGROW>
    at = placesInPlane(p);
    box = [min(v.mask(:, 1:2), [], 1); max(v.mask(:, 3:4), [], 1)];
    for q = at.'
        E = [E, viewEntities(v, q.', name)]; %#ok<AGROW>
        low = min(low, q(2) + box(1, 2));
    end
    size1 = max(size1, box(2, 1) - box(1, 1));
end
h = 0.02 * size1;
t = {sprintf('%s  %s', P.project, gbd.ui.str('cadassembly_name_assembly', lang)), gbd.ui.str('cadexport_dxf_note', lang)};
for k = 1:2
    E(end + 1) = struct('type', 'TEXT', 'layer', 'METIN', 'xy', [0, low - (1 + 2 * k) * h], 'r', [], ...
        'a0', [], 'a1', [], 'text', t{k}, 'h', h); %#ok<AGROW>
end
D = struct('layers', layers, 'entities', E, 'ltscale', size1 / 400);
gbd.cad.dxf.write(file, D);
end

function at = placesInPlane(p)
% Where the instances of a part stand in the plane, rows [z y]. Several at one height and one
% distance from the axis stand on a circle: one of them, turned up into the plane.
t = vertcat(p.instances.t);
r = hypot(t(:, 1), t(:, 2));
[~, ~, set] = uniquetol([t(:, 3), r], 1e-6, 'ByRows', true, 'DataScale', 1);
at = zeros(0, 2);
for k = 1:max(set)
    in = find(set == k);
    if isscalar(in) && abs(t(in, 1)) < 1e-6
        at(end + 1, :) = t(in, [3 2]); %#ok<AGROW>
    else
        at(end + 1, :) = [t(in(1), 3), r(in(1))]; %#ok<AGROW>
    end
end
end
