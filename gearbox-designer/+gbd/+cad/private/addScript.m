function file = addScript(J, name, text)
%ADDSCRIPT One more script in both folders of a CATIA job.
%   file = addScript(J, name, text): the script name with this text in Betikler of the folder of
%   the user and of the working folder; file is the one there. Both have to have it, as
%   gbd.cad.clearStage keeps a working folder that holds anything the user has not got.

for folder = {J.user, J.stage}
    file = fullfile(folder{1}, 'Betikler', name);
    gbd.io.writeAtomic(file, text);
end
end
