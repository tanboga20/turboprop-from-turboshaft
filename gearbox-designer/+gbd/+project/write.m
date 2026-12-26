function write(file, P)
%WRITE The project P written to file, a project file (.rgbproj.json).
%   gbd.project.write(file, P) writes gbd.project.encode(P) as UTF-8 through
%   gbd.io.writeAtomic: the file is written whole or not at all, so an error (a value
%   the format cannot hold, gbd:project:value; a folder that takes no file,
%   gbd:io:write) leaves an earlier file of that name as it was.

json = gbd.project.encode(P);
gbd.io.writeAtomic(file, json);
end
