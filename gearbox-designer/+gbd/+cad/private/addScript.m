function file = addScript(J, name, text, data)
%ADDSCRIPT One more script in both folders of a CATIA job.
%   file = addScript(J, name, text): the script name with this text in Betikler of the folder of
%   the user and of the working folder; file is the one there.
%   file = addScript(J, name, text, data) with the table data beside it. Both have to have it, as
%   gbd.cad.clearStage keeps a working folder that holds anything the user has not got. A script
%   that is taken away at once is left out (writeScript); gbd.cad.runScript then says so.

if nargin < 4
    data = '';
end
for folder = {J.user, J.stage}
    file = fullfile(folder{1}, 'Betikler', name);
    writeScript(file, text, data);
end
end
