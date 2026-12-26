function [J, F] = addDrawings(J, D)
%ADDDRAWINGS The sheets of a drawing plan in a CATIA job that is there already.
%   J = gbd.cad.addDrawings(J, D)
%   [J, F] = gbd.cad.addDrawings(J, D)
%     J    a job (gbd.cad.writeJob, or what its job.json holds) of the parts D was made of
%     D    a gbd.cad.drawingPlan output
%     F    written, kept, left: the ids of the sheets that were written, of those the job had
%          already, and of those it cannot draw, as it does not build their part or assembly
%
%   Every sheet gets a script that makes its CATDrawing from the saved part or assembly
%   (gbd.cad.drw.sheetScript) and its data file in Resimler (gbd.cad.drw.sheetFile), in both
%   folders of the job; J.scripts, job.json, run_all.bat and NASIL_CALISTIRILIR.txt name it. The
%   other sheets of the job stay.
%   A sheet that is there with the same content, its date aside, is kept with its drawing.
%   One that has changed is drawn anew: what CATIA made of the old one is moved to the folder
%   Resimler\eski-01, -02, ... of the user's folder, and nothing is deleted.
%   Errors: gbd:cad:staging, gbd:io:write, gbd:cad:olderJob for a sheet to be written in a job of
%   another version of the app (gbd.cad.olderJob), which stays as it is.

J.scripts = reshape(J.scripts, 1, []);
F = struct('written', {{}}, 'kept', {{}}, 'left', {{}});
sheets = reshape(D.sheets, 1, []);
if isempty(sheets)
    return
end
J = gbd.cad.stageJob(J);
older = gbd.cad.olderJob(J);
gbd.cad.collectJob(J);                          % what a run that was cut off has left there
[scripts, drawings] = deal(fullfile(J.user, 'Betikler'), fullfile(J.user, 'Resimler'));
[ok, why] = mkdir(drawings);
if ~ok
    error('gbd:io:write', 'Cannot make the folder %s: %s', drawings, why);
end
old = '';                                       % the folder of the drawings that are replaced
for s = sheets
    k = strcmp({J.scripts.partId}, 'assembly') & strcmp(s.kind, 'assembly') ...
        | strcmp({J.scripts.result}, ['CAD\' s.id '.CATPart']) & strcmp(s.kind, 'part');
    if ~any(k)
        F.left{end + 1} = s.id;
        continue
    end
    document = extractAfter(J.scripts(find(k, 1)).result, 'CAD\');
    mine = strcmp({J.scripts.partId}, ['drawing_' s.id]);
    file = fullfile(drawings, [s.id '.sheet.tsv']);
    text = gbd.cad.drw.sheetRecords(s);
    if any(mine) && isfile(file) && strcmp(undated(fileread(file, 'Encoding', 'UTF-8')), undated(text))
        F.kept{end + 1} = s.id;
        continue
    end
    if ~isempty(older{2})
        error('gbd:cad:olderJob', '%s', older{2});
    end
    old = putAside(J, s.id, old);
    gbd.io.writeAtomic(file, text);
    gbd.io.writeAtomic(fullfile(scripts, [s.id '-resim.wsf']), gbd.cad.drw.sheetScript(s, document));
    forget(fullfile(J.stage, 'Betikler', {[s.id '-resim.wsf'], 'catdraw.vbs'}));
    if ~any(mine)
        J.scripts(end + 1) = struct('file', [s.id '-resim.wsf'], 'kind', 'drawing', ...
            'partId', ['drawing_' s.id], 'result', ['Resimler\' s.id '.CATDrawing']);
    end
    F.written{end + 1} = s.id;
end
if ~isempty(F.written)
    library = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'cad_templates', 'catdraw.vbs');
    gbd.io.writeAtomic(fullfile(scripts, 'catdraw.vbs'), @(f) copyfile(library, f, 'f'));
    [batch, howTo] = jobTexts(J);
    gbd.io.writeAtomic(fullfile(J.user, 'run_all.bat'), batch);
    gbd.io.writeAtomic(fullfile(J.user, 'NASIL_CALISTIRILIR.txt'), howTo);
    gbd.io.writeAtomic(fullfile(J.user, 'job.json'), jsonencode(J, 'PrettyPrint', true));
end
J = gbd.cad.stageJob(J);
end

function forget(files)
% Copies in the working folder that stageJob makes again.
for f = files(isfile(files))
    delete(f{1});
end
end

function t = undated(t)
% The records of a sheet without the day it was written, which stands in its title block.
t = regexprep(t, '\d{4}-\d{2}-\d{2}', '');
end

function old = putAside(J, id, old)
% The files of a sheet that is to be drawn anew: those of the user into the folder old, which
% is made for the first of them, those of the working folder away, as these are its copies.
files = {'Resimler', [id '.CATDrawing']; 'Resimler', [id '.sheet.tsv']; 'Aktarım', [id '.pdf']; ...
    'Aktarım', [id '.dxf']; 'GeriOkuma', [id '.check.csv']};
drawn = isfile(fullfile(J.user, files(:, 1), files(:, 2)));
pairs = jobFolders();
for k = 1:size(files, 1)
    copy = fullfile(J.stage, pairs{strcmp(pairs(:, 2), files{k, 1}), 1}, files{k, 2});
    if isfile(copy)
        if ~drawn(k) && ~strcmp(files{k, 1}, 'GeriOkuma')       % a run that was not collected
            error('gbd:io:write', 'A drawing is in %s only.', copy);
        end
        delete(copy);
    end
end
if ~any(drawn([1 3 4 5]))                       % never drawn: only its data file, which goes
    return
end
if isempty(old)
    k = 1;
    while isfolder(fullfile(J.user, 'Resimler', sprintf('eski-%02d', k)))
        k = k + 1;
    end
    old = fullfile(J.user, 'Resimler', sprintf('eski-%02d', k));
    if ~mkdir(old)
        error('gbd:io:write', 'Cannot make the folder %s.', old);
    end
end
for k = reshape(find(drawn), 1, [])
    [ok, why] = movefile(fullfile(J.user, files{k, 1}, files{k, 2}), fullfile(old, files{k, 2}));
    if ~ok
        error('gbd:io:write', 'Cannot move %s: %s', files{k, 2}, why);
    end
end
end
