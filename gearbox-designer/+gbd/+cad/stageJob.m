function J = stageJob(J, opts)
%STAGEJOB The working folder of a CATIA job, made anew from the user's folder.
%   J = gbd.cad.stageJob(J)
%   J = gbd.cad.stageJob(J, opts)   opts of gbd.cad.stagingRoot, for a job whose folder
%                                   J.stage cannot be made any more
%
%   J is a gbd.cad.writeJob output or what job.json holds. The scripts, the parts, the
%   reports and the exports of J.user are copied to J.stage where they are missing, so that a
%   job goes on after the temporary folder has been cleaned. Files that are there stay as
%   they are. J.stage is J's when its folder can be made, else a new one of the same name
%   below gbd.cad.stagingRoot(opts).
%   A script that cannot be copied is left out, as gbd.cad.runScript says so when its turn
%   comes; only catlib.vbs, which every script needs, has to be there.
%   Errors: gbd:cad:staging; gbd:io:write for another file that cannot be copied.

if nargin < 2
    opts = struct();
end
if ~isfolder(J.stage) && ~mkdir(J.stage)
    opts.job = J.name;
    J.stage = fullfile(gbd.cad.stagingRoot(opts), J.name);
end
pairs = jobFolders();
for k = 1:size(pairs, 1)
    to = fullfile(J.stage, pairs{k, 1});
    if ~isfolder(to) && ~mkdir(to)
        error('gbd:io:write', 'Cannot make the folder %s.', to);
    end
    [~, ~, failed] = copyNew(fullfile(J.user, pairs{k, 2}), to, false);
    if strcmp(pairs{k, 1}, 'Betikler')
        failed = intersect(failed, {'catlib.vbs'});
    end
    if ~isempty(failed)
        error('gbd:io:write', 'Cannot copy %s to %s.', strjoin(failed, ', '), to);
    end
end
end
