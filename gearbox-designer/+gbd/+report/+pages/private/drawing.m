function f = drawing(res, name, title)
%DRAWING A drawing of a design as the figure of a report: a file per language.
%   f = drawing(res, name, title) for the file name of gbd.report.figures, 'gearbox_3d.png',
%   drawn when the report is written.
f = gbd.report.doc.figure(@(lang) fileOf(res, name, lang), title);
end

function file = fileOf(res, name, lang)
% The drawings of the last design are kept until each has been read (gbd.report.doc.html
% deletes a file it has read).
persistent of folder
key = {res.revision, res.arch, res.message_en, height(res.trace), lang};
if isempty(folder) || ~isequal(of, key) || ~isfile(fullfile(folder, name))
    folder = tempname;
    gbd.report.figures(res, folder, lang);
    of = key;
end
file = fullfile(folder, name);
end
