function [items, files, J] = jobItems(P, root, opts)
%JOBITEMS The scripts of a CATIA job of the part plan P in the folder root, written, not run.
%   items has an entry per script and files its paths; opts is that of gbd.cad.writeJob, which
%   gives the job J.

say = @gbd.calc.shared.say;
if ~isfolder(root)
    mkdir(root);
end
J = gbd.cad.writeJob(P, root, opts);
items = gbd.accept.item();
files = {};
for s = reshape(J.scripts, 1, [])
    file = fullfile(J.user, 'Betikler', s.file);
    files{end + 1} = file; %#ok<AGROW>
    d = dir(file);
    if isscalar(d) && d.bytes > 0
        items(end + 1) = gbd.accept.item({s.file, s.file}, 'ok'); %#ok<AGROW>
    else
        items(end + 1) = gbd.accept.item({s.file, s.file}, 'error', say('accept_file_missing')); %#ok<AGROW>
    end
end
end
