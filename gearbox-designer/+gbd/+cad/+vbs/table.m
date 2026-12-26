function txt = table(head, rows)
%TABLE The table beside a CATIA script, with the coordinates and lists the script draws.
%   txt = gbd.cad.vbs.table(head, rows): head a cellstr, the names of the columns with their
%   units; rows a cell array with a row for each line of the table and a column for each name,
%   texts and numbers, '' or [] for an empty cell. txt is the text of <script>.csv: UTF-8 with
%   its mark, CR LF line ends, cells separated by semicolons, numbers with ten significant
%   digits and a decimal point. catlib.vbs reads it (RowsOf). Numbers are rounded to 1e-12,
%   so that a zero is written as 0.
%   Error gbd:cad:vbsNumber for a number that is not finite, gbd:cad:vbsTable for a text that
%   would break the table.

rows = cellfun(@cellText, rows, 'UniformOutput', false);
line = cell(size(rows, 1) + 1, 1);
line{1} = strjoin(head, ';');
for k = 1:size(rows, 1)
    line{k + 1} = strjoin(rows(k, :), ';');
end
txt = [char(65279) strjoin(line, sprintf('\r\n')) sprintf('\r\n')];
end

function s = cellText(x)
if isempty(x)
    s = '';
elseif ischar(x) || isstring(x)
    s = char(x);
    if ~isempty(regexp(s, '[;"\r\n]', 'once'))
        error('gbd:cad:vbsTable', 'The text %s cannot stand in a table.', s);
    end
else
    s = gbd.cad.vbs.num(round(x, 12));
end
end
