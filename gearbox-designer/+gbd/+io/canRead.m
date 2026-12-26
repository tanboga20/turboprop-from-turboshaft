function tf = canRead(file)
%CANREAD Whether a file is there and Windows lets the app read it.
%   tf = gbd.io.canRead(file): its first letter is read. A file that a virus scanner has
%   locked is still listed in its folder, but it cannot be opened. An empty file counts as one
%   that cannot be read: the app writes none.

fid = fopen(char(file), 'r');
tf = fid >= 0;
if tf
    [~, n] = fread(fid, 1);
    fclose(fid);
    tf = n == 1;
end
end
