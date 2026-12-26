function v = writeVersion(folder)
%WRITEVERSION The version of the calculation into the folder of the stored results (code.txt).
%   v = gbd.results.writeVersion(folder), data/results by default. The compiled app reads it there
%   (gbd.results.version).

if nargin < 1
    folder = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'results');
end
if ~isfolder(folder)
    mkdir(folder);
end
v = gbd.results.version(true);
gbd.io.writeAtomic(fullfile(folder, 'code.txt'), [v newline]);
end
