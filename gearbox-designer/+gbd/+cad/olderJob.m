function why = olderJob(J)
%OLDERJOB Whether the folder of a CATIA job was written by another version of the app.
%   why = gbd.cad.olderJob(J): {tr, en}, what the user reads when a script is to be added to such a
%   job, {'', ''} for a job of this version. J is in its working folder (gbd.cad.stageJob).
%
%   Every script of a job uses the catlib.vbs that was written with it. A script of today beside
%   the library of another version calls what that one does not have and stops with an error. So
%   gbd.cad.addDrawings, stagePictures, motionVideo and runExport ask here before they add one.
%   What the job holds already runs as it did. Without the file, gbd.cad.lostScripts speaks.

why = {'', ''};
file = fullfile(J.stage, 'Betikler', 'catlib.vbs');
own = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'cad_templates', 'catlib.vbs');
if gbd.io.canRead(file) && ~strcmp(plain(file), plain(own))
    why = gbd.calc.shared.say('cadjob_older');
end
end

function text = plain(file)
% What is in it, with the same ends of the lines everywhere.
text = strrep(fileread(file, 'Encoding', 'UTF-8'), sprintf('\r'), '');
end
