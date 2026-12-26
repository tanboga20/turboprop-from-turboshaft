function done = clearStage(J)
%CLEARSTAGE Deletes the working folder of a CATIA job once the user has everything in it.
%   done = gbd.cad.clearStage(J), J a gbd.cad.writeJob output or what job.json holds. The
%   folder J.stage is deleted only when every part, export and report in it lies in J.user
%   with the same size and nothing is left in CAD\tmp, where a part waits that was saved but
%   not yet checked. Otherwise it stays as it is and done is false; true also when the folder
%   is gone already. gbd.cad.stageJob makes it anew.

done = true;
if ~isfolder(J.stage)
    return
end
pairs = jobFolders();
for k = 1:size(pairs, 1)
    list = dir(fullfile(J.stage, pairs{k, 1}, '**', '*'));
    for f = reshape(list(~[list.isdir] & ~endsWith({list.name}, {'.step', '.alerts'})), 1, [])
        at = erase(fullfile(f.folder, f.name), [fullfile(J.stage, pairs{k, 1}) filesep]);
        there = dir(fullfile(J.user, pairs{k, 2}, at));
        if ~isscalar(there) || there.bytes ~= f.bytes
            done = false;
            return
        end
    end
end
done = rmdir(J.stage, 's');
end
