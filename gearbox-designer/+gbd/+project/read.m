function [P, notes] = read(file, lang)
%READ The project in file, a project file (.rgbproj.json).
%   [P, notes] = gbd.project.read(file) reads file as UTF-8 and decodes it
%   (gbd.project.decode: its errors, and notes on the fields it left out).
%   [P, notes] = gbd.project.read(file, lang) gives the messages of the errors in lang,
%   'tr' (default) or 'en'. Error gbd:project:read when the file cannot be read.

if nargin < 2
    lang = 'tr';
end
fid = fopen(char(file), 'r', 'n', 'UTF-8');
if fid < 0
    error('gbd:project:read', '%s', sprintf(gbd.ui.str('project_err_read', lang), char(file)));
end
text = fread(fid, [1 Inf], '*char');
fclose(fid);
if startsWith(text, char(65279))            % a byte order mark another editor wrote
    text = text(2:end);
end
[P, notes] = gbd.project.decode(text, lang);
end
