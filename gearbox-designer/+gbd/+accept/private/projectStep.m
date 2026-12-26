function r = projectStep(C)
%PROJECTSTEP The project file: every input of the design with its source and the inputs of
%   the calculators, written and read back.

P = projectOf(C);
file = fullfile(C.folder, 'proje.rgbproj.json');
gbd.project.write(file, P);
[Q, notes] = gbd.project.read(file, C.lang);
items = readItem('proje.rgbproj.json', isempty(notes) && strcmp(gbd.project.encode(Q), gbd.project.encode(P)));
r = gbd.accept.outcome(items, [], file, {file});
end
