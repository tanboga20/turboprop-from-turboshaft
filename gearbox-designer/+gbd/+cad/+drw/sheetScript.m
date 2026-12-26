function txt = sheetScript(sheet, document)
%SHEETSCRIPT The CATIA script that makes the CATDrawing of a sheet.
%   txt = gbd.cad.drw.sheetScript(sheet, document): sheet of gbd.cad.drawingPlan, document the
%   saved part or product it shows, 'RGB-01-001.CATPart' in the folder CAD. txt is the text of
%   <id>-resim.vbs, ASCII with CR LF line ends.
%
%   The script opens the document, only to read it, draws the data file Resimler\<id>.sheet.tsv
%   (gbd.cad.drw.sheetFile) with the procedures of catdraw.vbs, writes Aktarim\<id>.pdf and
%   <id>.dxf, lists what the drawing holds in GeriOkuma\<id>.check.csv, which
%   gbd.cad.compareSheet reads, and saves Resimler\<id>.CATDrawing. With that file there it
%   ends at once and changes nothing.

lit = @gbd.cad.vbs.lit;
step = {'OpenSaved', sprintf('OpenSaved %s', lit(document))
    'ReadSheetData', sprintf('ReadSheetData %s', lit([sheet.id '.sheet.tsv']))
    'NewDrawing', 'NewDrawing'
    'AddViews', 'AddViews'
    'AddAxes', 'AddAxes'
    'AddDims', 'AddDims'
    'DrawPrims', 'DrawPrims'
    'UpdateDrawing', 'UpdateDrawing'
    'ExportSheet', sprintf('ExportSheet %s', lit(sheet.id))
    'ListChecklist', 'ListChecklist'
    'SafeSaveAs', sprintf('SaveDrawing %s', lit(sheet.id))};
line = {gbd.cad.vbs.loadLibrary(sprintf('%s-resim.vbs - the drawing of %s', sheet.id, document))
    'ExecuteGlobal files.OpenTextFile(files.GetParentFolderName(WScript.ScriptFullName) & "\catdraw.vbs").ReadAll'
    sprintf('StartSheet %s', lit(sheet.id))
    'Connect'
    'On Error Resume Next'};
for k = 1:size(step, 1)
    line = [line; {''; ['BeginStep ' lit(step{k, 1})]; step{k, 2}; 'Check'}]; %#ok<AGROW>
end
txt = strrep(strjoin([line; {''; 'EndReport'; ''}], newline), newline, sprintf('\r\n'));
end
