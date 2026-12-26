function html = changelog(lang)
%CHANGELOG The release notes of the app as an HTML page, in a language.
%   html = gbd.about.changelog(lang) is a page (for a uihtml) listing every version of
%   data/changelog.csv (columns version, tr, en; one row per version, oldest first, no
%   dates), the newest first, each with its notes in lang, 'tr' or 'en'.

T = readNotes();
items = '';
for k = height(T):-1:1
    items = [items sprintf('<h3>%s</h3><p>%s</p>', ...
        gbd.ui.esc(sprintf(gbd.ui.str('project_about_version', lang), char(T.version(k)))), ...
        gbd.ui.esc(char(T.(lang)(k))))]; %#ok<AGROW>
end
html = ['<!DOCTYPE html><html><head><meta charset="utf-8"><style>' ...
    'body{margin:0;padding:4px 10px;font-family:"Segoe UI",Arial,sans-serif;font-size:12.5px;' ...
    'color:#1d2733;line-height:1.45}h3{margin:10px 0 2px;font-size:13px;color:#1b3b63}' ...
    'p{margin:0 0 6px}</style></head><body>' items '</body></html>'];
end

function T = readNotes()
% The rows of data/changelog.csv, every column text.
file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'changelog.csv');
T = gbd.lib.readLibrary(file, {});
end
