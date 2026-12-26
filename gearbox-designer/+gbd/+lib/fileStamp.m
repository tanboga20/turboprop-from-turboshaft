function [stamp, there, whole] = fileStamp(file)
%FILESTAMP When a file was changed and how long it is, to tell whether a table read from it is still good.
%   [stamp, there, whole] = gbd.lib.fileStamp(file): there says whether the file exists and whole whether its
%   name holds the whole path. In a calculation on a thread of its own there is no Java, so the folder is asked.
file = char(file);
try
    f = java.io.File(file);
    [stamp, there, whole] = deal(sprintf('%d %d', f.lastModified(), f.length()), f.isFile(), f.isAbsolute());
catch
    d = dir(file);
    there = isscalar(d) && ~d.isdir;
    stamp = '0 0';
    if there
        stamp = sprintf('%.8f %d', d.datenum, d.bytes);
    end
    whole = ~isempty(regexp(file, '^([A-Za-z]:)?[\\/]', 'once'));
end
end
