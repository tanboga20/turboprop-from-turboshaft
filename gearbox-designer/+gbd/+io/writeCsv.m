function writeCsv(file, C, lang)
%WRITECSV A cell array as a CSV file for a spreadsheet in an interface language.
%   gbd.io.writeCsv(file, C, lang) writes the cells C to file (gbd.io.writeAtomic): UTF-8
%   with a byte order mark, the cells separated by ';', every row as wide as C and ended by
%   CR LF. A number is written with ten significant digits ('%.10g') and the decimal mark
%   of lang, a comma in Turkish ('tr') and a point in English ('en'); an empty cell stays
%   empty; a text holding ';', '"' or a line break is quoted, its quotes doubled.
%   Error gbd:io:write when the file cannot be written.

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
% One cell as a field of the file.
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
