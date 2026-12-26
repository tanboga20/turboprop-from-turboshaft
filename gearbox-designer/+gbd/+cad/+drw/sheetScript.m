function txt = sheetScript(sheet, document)
%SHEETSCRIPT The CATIA script that makes the CATDrawing of a sheet.
%   txt = gbd.cad.drw.sheetScript(sheet, document): sheet of gbd.cad.drawingPlan, document the
%   saved part or product it shows, 'RGB-01-001.CATPart' in the folder CAD. txt is the text of
%   <id>-resim.wsf (gbd.cad.vbs.scriptFile).
%
%   The script opens the document, only to read it, draws the data file Resimler\<id>.sheet.tsv
%   (gbd.cad.drw.sheetFile) with the procedures of catdraw.vbs, writes Aktarim\<id>.pdf and
%   <id>.dxf, lists what the drawing holds in GeriOkuma\<id>.check.csv, which
%   gbd.cad.compareSheet reads, and saves Resimler\<id>.CATDrawing. With that file there it
%   ends at once and changes nothing.

lit = @gbd.cad.vbs.lit;
line = {''; ''' The report of this run. A drawing that is already there is left as it is.'
    sprintf('StartSheet %s', lit(sheet.id))
    'Connect'
    'On Error Resume Next'};
add('The saved part or product, only read', 'OpenSaved', sprintf('OpenSaved %s', lit(document)));
add('What to draw: views, dimensions, lines and texts', 'ReadSheetData', ...
    sprintf('ReadSheetData %s', lit([sheet.id '.sheet.tsv'])));
add('A new drawing on the paper of the sheet', 'NewDrawing', 'NewDrawing');
add('The views and sections of the part', 'AddViews', 'AddViews');
add('The centre lines', 'AddAxes', 'AddAxes');
add('The dimensions', 'AddDims', 'AddDims');
add('The frame, the title block, tables, notes, signs and tolerance frames', 'DrawPrims', 'DrawPrims');
add('The drawing brought up to date', 'UpdateDrawing', 'UpdateDrawing');
add('The drawing as PDF and DXF in the folder Aktarim', 'ExportSheet', sprintf('ExportSheet %s', lit(sheet.id)));
add('What the drawing holds, for the comparison with the plan', 'ListChecklist', 'ListChecklist');
add('The drawing saved in the folder Resimler', 'SafeSaveAs', sprintf('SaveDrawing %s', lit(sheet.id)));
txt = gbd.cad.vbs.scriptFile([sheet.id '-resim.wsf'], sprintf(['makes the drawing of %s. ' ...
    'What it draws stands in Resimler\\%s.sheet.tsv'], document, sheet.id), [line; {''; 'EndReport'}], 'catdraw.vbs');

    function add(about, name, call)
        line = [line; gbd.cad.vbs.step(about, name, call)];
    end
end
