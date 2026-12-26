function p = styled(p, style)
%STYLED Elements of an outline with the field style: 'visible', 'thin' or 'centre'.

if isempty(p)
    names = [fieldnames(gbd.cad.drw.prim()); {'style'}];
    p = cell2struct(cell(numel(names), 1, 0), names, 1);
    return
end
[p.style] = deal(style);
end

