function r = scriptsStep(C)
%SCRIPTSSTEP The CATIA scripts of the parts, written but not run: this run starts no CATIA.

[items, files, J] = jobItems(C.got.cad_plan, fullfile(C.folder, 'CATIA'), struct());
r = gbd.accept.outcome(items, [], J, files);
end
