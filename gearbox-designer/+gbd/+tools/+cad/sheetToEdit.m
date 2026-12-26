function in = sheetToEdit(ctx, id)
%SHEETTOEDIT A sheet of the design as the drawing workspace opens it, to be edited.
%   in = gbd.tools.cad.sheetToEdit(ctx, id), ctx the shell and id the name of the sheet
%   (gbd.tools.cad.DrawingState, list), are inputs for cad.sketch (gbd.tools.cad.SketchPage):
%     drawing   the sheet with what the user has drawn on it (gbd.sketch.fromSheet), as text
%     sheet     id, partId, name_tr, name_en, and base, what can be changed as it is now, all
%               in one JSON text, as a project file holds it
%   [] when the design has no sheet of that name.

S = gbd.tools.cad.DrawingState.of(ctx);
L = list(S, ctx);
L = L(strcmp({L.id}, id));
in = [];
if isempty(L)
    return
end
[M, base] = gbd.sketch.fromSheet(sheet(S, ctx, id), drawn(S, L.partId));
L.base = gbd.sketch.encode(base);
in = struct('drawing', gbd.sketch.encode(M), 'sheet', jsonencode(L));
end
