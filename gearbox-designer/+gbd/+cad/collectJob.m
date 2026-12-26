function C = collectJob(J)
%COLLECTJOB The results of a CATIA job brought to the user's folder.
%   C = gbd.cad.collectJob(J) copies the parts, the exports and the reports of J.stage to
%   the folders CAD, Aktarım, GeriOkuma and Resimler of J.user. Each copy is made under a temporary
%   name, its size compared and only then given its name, so that no half file is left.
%   A file that is already there is not written over, with one exception: a report, to which
%   the scripts only add lines, is replaced by its longer version.
%   Fields of C, cells of names below J.user:
%     moved     copied now
%     skipped   were there already
%     failed    could not be copied

pairs = jobFolders();
pairs = pairs(~strcmp(pairs(:, 1), 'Betikler'), :);
[C.moved, C.skipped, C.failed] = deal(cell(1, 0));
for k = 1:size(pairs, 1)
    grows = strcmp(pairs{k, 1}, 'GeriOkuma');
    [moved, skipped, failed] = copyNew(fullfile(J.stage, pairs{k, 1}), fullfile(J.user, pairs{k, 2}), grows);
    under = @(names) fullfile(pairs{k, 2}, names);
    C.moved = [C.moved, under(moved)];
    C.skipped = [C.skipped, under(skipped)];
    C.failed = [C.failed, under(failed)];
end
end
