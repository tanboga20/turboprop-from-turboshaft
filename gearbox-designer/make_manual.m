function files = make_manual(lang, outDir, varargin)
%MAKE_MANUAL The user manual, Turkish and English, as HTML and PDF.
%   files = make_manual(lang, outDir) makes the manual in lang, 'tr', 'en' or 'all'
%   (both), and writes it to outDir ('' or not given: out/manual of the app):
%     Kullanim_Kilavuzu-<version>.html and .pdf, User_Manual-<version>.html and .pdf
%     pages_tr.csv, pages_en.csv   'tool;page', the page of the chapter of each tool
%   and returns, a struct per language, the paths written and the screenshots that have
%   no image (gbman.build). The texts are those of the folder manual; the names, inputs,
%   results, formulas and numbers are read from the app as it is now, and the
%   screenshots are taken from its window (gbman.shots, when it is there). The PDF is
%   printed by Microsoft Edge.
%   files = make_manual(lang, outDir, Name, Value) passes options on to gbman.build:
%   'Shots', the folder of images already taken, 'Pdf', false for the HTML alone.
%   A text that names something the app does not have stops it with the file and the line
%   (gbman.render); what is not described at all is found by tests/ManualTest.m.

root = fileparts(mfilename('fullpath'));
gbd_setup();
addpath(fullfile(root, 'manual'));
if nargin < 2 || isempty(outDir)
    outDir = fullfile(root, 'out', 'manual');
end
if strcmp(lang, 'all')
    langs = {'tr', 'en'};
else
    langs = cellstr(lang);
end
files = cell(1, numel(langs));
for k = 1:numel(langs)
    options = varargin;
    if ~any(strcmpi(varargin(1:2:end), 'Shots')) && ~isempty(which('gbman.shots'))
        shots = fullfile(outDir, ['shots_' langs{k}]);
        gbman.shots(langs{k}, shots, cellstr(gbman.shotList().shot));
        options = [options, {'Shots', shots}]; %#ok<AGROW>
    end
    files{k} = gbman.build(langs{k}, outDir, options{:});
    fprintf('make_manual: %s written\n', files{k}.html);
    if ~isempty(files{k}.missing)
        warning('gbman:shot', 'No image yet: %s.', strjoin(files{k}.missing, ', '));
    end
end
files = [files{:}];
end
