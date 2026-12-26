function sheetFile(sheet, file)
%SHEETFILE A sheet as the data file from which catdraw.vbs makes the CATDrawing.
%   gbd.cad.drw.sheetFile(sheet, file), sheet of gbd.cad.drawingPlan, file '<id>.sheet.tsv': the
%   text of gbd.cad.drw.sheetRecords in UTF-8 without a byte order mark. gbd.cad.drw.readSheetFile
%   reads it.
%   Error gbd:io:write.

gbd.io.writeAtomic(file, gbd.cad.drw.sheetRecords(sheet));
end
