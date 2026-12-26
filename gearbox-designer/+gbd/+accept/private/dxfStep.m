function r = dxfStep(C)
%DXFSTEP The tooth profile of every gear and ring as a DXF drawing, read back.
%   The outline read must be closed and reach the tip circle of the part.

folder = fullfile(C.folder, 'DXF');
mkdir(folder);
items = gbd.accept.item();
files = {};
for p = reshape(C.got.cad_plan.parts, 1, [])
    if isempty(p.gear)
        continue
    end
    file = fullfile(folder, [p.file '.dxf']);
    files{end + 1} = file; %#ok<AGROW>
    gbd.cad.toothDxf(file, p, C.lang);
    E = gbd.cad.dxf.read(file);
    o = E(strcmp({E.layer}, 'PROFIL'));
    same = isscalar(o) && isequal(o.xy(1, :), o.xy(end, :));
    if same
        d = 2 * hypot(o.xy(:, 1), o.xy(:, 2));
        tip = max(d);
        if p.gear.internal
            tip = min(d);
        end
        same = abs(tip - p.gear.da) < 1e-3 * p.gear.mn;
    end
    it = readItem([p.file '.dxf'], same);
    [it.label_tr, it.label_en] = deal(p.name_tr, p.name_en);
    items(end + 1) = it; %#ok<AGROW>
end
r = gbd.accept.outcome(items, [], [], files);
end
