function writeCalcCsv(file, entry, S, in, out, lang)
%WRITECALCCSV The calculation sheet of a calculator as a CSV file.
%   gbd.report.writeCalcCsv(file, entry, S, in, out, lang) writes the cells of
%   gbd.report.calcSheet(entry, S, in, out, lang) to file (gbd.io.writeCsv): UTF-8
%   with a byte order mark, so a spreadsheet reads its Turkish letters, the cells
%   separated by ';', every row as wide as the sheet and ended by CR LF. A number is
%   written with ten significant digits ('%.10g') and the decimal mark of lang, a comma
%   in Turkish and a point in English, as a spreadsheet in that language reads it; a
%   value not known is an empty cell; a text holding ';', '"' or a line break is quoted,
%   its quotes doubled.

lang = checkLang(lang);
gbd.io.writeCsv(file, gbd.report.calcSheet(entry, S, in, out, lang), lang);
end
