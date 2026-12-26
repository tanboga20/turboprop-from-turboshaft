function why = outdated(engines, folder)
%OUTDATED Why the finite element results that come with the app are out of date.
%   why = gbd.fea.outdated() is a cell of sentences, {} when the calculations are still those
%   the results were made with: the program and data files of each analysis against the list
%   data/fea/code.csv (gbd.fea.versions).
%   why = gbd.fea.outdated(engines) also calculates the designs of these library engines, a
%   name or a cell of names, and compares what an analysis takes from them with what its
%   stored result was made from. That takes one to three minutes per engine.
%   gbd.fea.outdated(engines, folder) reads another folder than data/fea.
%   Results that are out of date never appear for a new design (gbd.fea.fingerprint), but the
%   page would show them for the engines of the library. make_fea_results renews them.
%   For the source folder: the compiled app cannot read its own program files.

if nargin < 1
    engines = {};
end
if nargin < 2
    folder = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'fea');
end
why = {};
now = tempname;
remover = onCleanup(@() rmdir(now, 's'));
gbd.fea.writeVersions(now);
[old, new] = deal(gbd.fea.versions('', folder), gbd.fea.versions('', now));
for A = gbd.fea.analyses()
    [a, b] = deal(old(old.analysis == A.id, :), new(new.analysis == A.id, :));
    changed = setxor(a.file + " " + a.hash, b.file + " " + b.hash);
    if ~isempty(changed)
        files = unique(extractBefore(changed, " "));
        why{end + 1} = sprintf('%s: its calculation has changed since (%s).', A.id, strjoin(files, ', ')); %#ok<AGROW>
    end
end
for e = reshape(cellstr(engines), 1, [])
    [R, L] = gbd.fea.library(e{1}, folder);
    [res, layouts] = gbd.fea.libraryRuns(e{1});
    is = @(X) strjoin({X([X.ok]).arch}, ' ');
    if ~strcmp(is(L), is(layouts))
        why{end + 1} = sprintf('%s: the layouts with a design are %s, the results have %s.', e{1}, is(layouts), is(L)); %#ok<AGROW>
    end
    for l = layouts([layouts.ok])
        own = gbd.fea.designOf(res, l.arch);
        for A = gbd.fea.analyses()
            keys = {};
            if ~isempty(R)
                keys = {R(strcmp({R.arch}, l.arch) & strcmp({R.analysis}, A.id)).key};
            end
            if ~isequal(sort(keys), sort({gbd.fea.casesOf(own, A.id).key}))
                why{end + 1} = sprintf('%s %s, %s: the design has changed since.', e{1}, l.arch, A.id); %#ok<AGROW>
            end
        end
    end
end
end
