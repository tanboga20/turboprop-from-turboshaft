function h = codeHash(file)
%CODEHASH The fingerprint of a program or data file of the app, its comments left out.
%   h = gbd.fea.codeHash(file) is 16 hexadecimal digits from the lines of file. A comment, an
%   empty line, the spaces at the ends of a line and the kind of the line ends change no
%   result, so they do not count in a program file (.m).
lines = strtrim(splitlines(string(fileread(file, 'Encoding', 'UTF-8'))));
if endsWith(file, '.m')
    lines = lines(strlength(lines) > 0 & ~startsWith(lines, "%"));
else
    lines = lines(strlength(lines) > 0);
end
h = gbd.fea.sha256(strjoin(lines, newline));
h = h(1:16);
end
