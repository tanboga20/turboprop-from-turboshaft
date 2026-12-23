function writeVersions(folder)
%WRITEVERSIONS The version of each finite element analysis: the files it is made of.
%   gbd.fea.writeVersions(folder) writes code.csv into folder (data/fea by default) with a row
%   for every file of the app an analysis needs and its hash (gbd.fea.codeHash). What only
%   writes a report or a page (+report, +ui, +tools) does not change a result and is left out.
%   gbd.fea.versions reads the file.

root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
if nargin < 1
    folder = fullfile(root, 'data', 'fea');
end
if ~isfolder(folder)
    mkdir(folder);
end
lines = {'analysis;file;hash'};
for A = gbd.fea.analyses()
    start = fullfile(root, '+gbd', '+calc', ['+' A.id]);
    files = matlab.codetools.requiredFilesAndProducts({fullfile(start, 'compute.m'), ...
        fullfile(start, 'spec.m')});
    files = strrep(extractAfter(string(files), strlength(root) + 1), '\', '/');
    files = files(startsWith(files, "+gbd/") & ~startsWith(files, ["+gbd/+report/", "+gbd/+ui/", "+gbd/+tools/"]));
    files = unique([files, string(A.data)]);
    for f = files
        lines{end + 1} = sprintf('%s;%s;%s', A.id, f, gbd.fea.codeHash(fullfile(root, f))); %#ok<AGROW>
    end
end
gbd.io.writeAtomic(fullfile(folder, 'code.csv'), [strjoin(lines, newline) newline]);
end
