function X = csvCells(file)
%CSVCELLS The cells of a CSV file of the app as text, a cell array with '' for an empty one.
%   Separator ';', texts with ';', '"' or a line break in quotes (gbd.io.writeCsv).

fid = fopen(file, 'r', 'n', 'UTF-8');
text = fread(fid, [1 Inf], '*char');
fclose(fid);
text = erase(text, char(65279));
[cells, ends] = regexp(text, '("(?:[^"]|"")*"|[^;\r\n]*)(;|\r\n|$)', 'tokens', 'end');
cells = cells(ends <= numel(text));
X = {};
[row, col] = deal(1);
for k = 1:numel(cells)
    c = cells{k}{1};
    if startsWith(c, '"')
        c = strrep(c(2:end - 1), '""', '"');
    end
    X{row, col} = c; %#ok<AGROW>
    col = col + 1;
    if ~strcmp(cells{k}{2}, ';')
        [row, col] = deal(row + 1, 1);
        if k == numel(cells) || ends(k) == numel(text)
            break
        end
    end
end
X(cellfun(@isempty, X)) = {''};
end
