function r = scriptsStep(C)
%SCRIPTSSTEP The CATIA scripts of the parts, written but not run: this run starts no CATIA.

say = @gbd.calc.shared.say;
root = fullfile(C.folder, 'CATIA');
mkdir(root);
J = gbd.cad.writeJob(C.got.cad_plan, root);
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
r = gbd.accept.outcome(items, [], J, files);
end
