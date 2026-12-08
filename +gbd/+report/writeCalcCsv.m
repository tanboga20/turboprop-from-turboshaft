function writeCalcCsv(file, entry, S, in, out, lang)
%WRITECALCCSV The calculation sheet of a calculator as a CSV file.
%   gbd.report.writeCalcCsv(file, entry, S, in, out, lang) writes the cells of
%   gbd.report.calcSheet(entry, S, in, out, lang) to file (gbd.io.writeAtomic): UTF-8
%   with a byte order mark, so a spreadsheet reads its Turkish letters, the cells
%   separated by ';', every row as wide as the sheet and ended by CR LF. A number is
%   written with ten significant digits ('%.10g') and the decimal mark of lang, a comma
%   in Turkish and a point in English, as a spreadsheet in that language reads it; a
%   value not known is an empty cell; a text holding ';', '"' or a line break is quoted,
%   its quotes doubled.

lang = checkLang(lang);
C = gbd.report.calcSheet(entry, S, in, out, lang);
mark = '.';
if strcmp(lang, 'tr')
    mark = ',';
end
lines = cell(size(C, 1), 1);
for r = 1:size(C, 1)
    lines{r} = strjoin(cellfun(@(c) field(c, mark), C(r, :), 'UniformOutput', false), ';');
end
text = [strjoin(lines, sprintf('\r\n')) sprintf('\r\n')];
bytes = [uint8([239 187 191]), unicode2native(text, 'UTF-8')];
gbd.io.writeAtomic(file, @(tmp) writeBytes(tmp, bytes));
end

function s = field(c, mark)
% One cell of the sheet as a field of the file.
if isempty(c)
    s = '';
elseif isnumeric(c) || islogical(c)
    s = strrep(sprintf('%.10g', double(c)), '.', mark);
else
    s = char(c);
    if any(ismember(s, sprintf(';"\r\n')))
        s = ['"' strrep(s, '"', '""') '"'];
    end
end
end

function writeBytes(file, bytes)
fid = fopen(file, 'w');
if fid < 0
    error('gbd:io:write', 'Cannot write %s.', file);
end
closer = onCleanup(@() fclose(fid));
fwrite(fid, bytes);
end
