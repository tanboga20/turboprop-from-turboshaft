function [ok, notes] = dxf(file, M, lang)
%DXF A drawing as a DXF file of AutoCAD Release 12 with its real size in mm.
%   [ok, notes] = gbd.sketch.out.dxf(file, M, lang) writes every layer and entity of M
%   (gbd.sketch.toDrawing, gbd.cad.dxf.write), texts in Arial, without the frame and the
%   title block, which belong to the paper. The file is read back: ok is true when it holds as
%   many entities as were written and its drawing lies in the same box within 1e-6 mm. notes
%   (gbd.sketch.refusal) says what the file has another kind for. Error gbd:io:write when the
%   file cannot be written.

[D, notes] = gbd.sketch.toDrawing(M, lang);
gbd.cad.dxf.write(file, D);
[N, R] = gbd.sketch.readDxf(file);
ok = strcmp(R.state, 'read') && isempty(R.left) && numel(N.entities) == numel(D.entities);
if ok
    want = boxOf(D.entities(~strcmp({D.entities.type}, 'TEXT')));
    B = gbd.sketch.geom.boxes(gbd.sketch.geom.scene(N, find(~strcmp({N.entities.type}, 'text'))));
    ok = isempty(want) || max(abs([min(B(:, 1:2), [], 1), max(B(:, 3:4), [], 1)] - want)) ...
        <= 1e-6 * max(1, max(abs(want)) / 1e3);         % the file has ten digits
end
end

function b = boxOf(E)
% The box of the curves as they were given to the writer.
P = cell(1, numel(E));
for k = 1:numel(P)
    e = E(k);
    switch e.type
        case 'POLYLINE'
            b = [e.b; zeros(size(e.xy, 1) * isempty(e.b), 1)];
            P{k} = gbd.sketch.geom.pieces('polyline', struct('p', e.xy, 'b', b, 'closed', false));
        otherwise
            P{k} = gbd.sketch.geom.pieces(lower(e.type), struct('p', e.xy, 'r', e.r, 'a0', e.a0, 'a1', e.a1));
    end
end
P = vertcat(P{:});
b = [];
if ~isempty(P)
    B = gbd.sketch.geom.boxes(P);
    b = [min(B(:, 1:2), [], 1), max(B(:, 3:4), [], 1)];
end
end
