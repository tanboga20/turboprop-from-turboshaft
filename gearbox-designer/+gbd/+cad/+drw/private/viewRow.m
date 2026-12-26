function v = viewRow(name, label, type, hv, side)
%VIEWROW An element of the views of a sheet (gbd.cad.drw.viewsOf) with its fields at rest.

v = struct('name', name, 'label_tr', label, 'label_en', label, 'type', type, 'main', false, 'optional', false, 'hv', hv, ...
    'parent', '', 'cut', [], 'side', side, 'turn', 0, 'offset', 0, 'clip', [], 'box2', [], 'at', NaN, 'outline', [], 'hatch', {{}}, 'hatchStyle', [], ...
    'added', zeros(0, 4), 'mask', zeros(0, 4), 'limits', zeros(0, 4), 'scale', NaN, 'origin', [NaN NaN], 'box', []);
end

