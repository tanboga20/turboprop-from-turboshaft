function files = make_manual(lang, outDir, varargin)
%MAKE_MANUAL The user manual, Turkish and English, as HTML and PDF.
%   files = make_manual(lang, outDir) makes the manual in lang, 'tr', 'en' or 'all'
%   (both), and writes it to outDir ('' or not given: out/manual of the app):
%     Kullanim_Kilavuzu-<version>.html and .pdf, User_Manual-<version>.html and .pdf
%     pages_tr.csv, pages_en.csv   'tool;page', the page of the chapter of each tool
%   and returns, a struct per language, the paths written and the screenshots that have
%   no image (gbman.build); each of these is named with its reason in the command window.
%   The texts are those of the folder manual; the names, inputs, results, formulas and
%   numbers are read from the app as it is now, and the screenshots are taken from its
%   window (gbman.shots). The PDF is printed by Microsoft Edge.
%   files = make_manual(lang, outDir, Name, Value) passes options on to gbman.build:
%   'Shots', the folder of images already taken, 'Pdf', false for the HTML alone. With
%   'Rest', true the screenshots that this folder lacks are taken first, into it.
%   make_manual(lang, outDir, 'Part', [p n]) takes only part p of n of the screenshots, into
%   outDir/shots_<lang>, and builds nothing: so several machines share them (README.md).
%   A text that names something the app does not have stops it with the file and the line
%   (gbman.render); what is not described at all is found by tests/ManualTest.m.

root = fileparts(fileparts(mfilename('fullpath')));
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
own = {'Part', 'Shots', 'Rest'};
given = cell2struct({[], '', false}, own, 2);
isOwn = reshape(ismember(lower(string(varargin(1:2:end))), lower(own)), 1, []);
for k = find(isOwn)
    given.(own{strcmpi(own, varargin{2 * k - 1})}) = varargin{2 * k};
end
options = varargin(repelem(~isOwn, 2));
part = [1 1];
if ~isempty(given.Part)
    part = given.Part;
end
for k = 1:numel(langs)
    shots = char(given.Shots);
    if isempty(shots)
        shots = fullfile(outDir, ['shots_' langs{k}]);
        names = cellstr(gbman.shotList().shot);
    elseif given.Rest
        names = cellstr(gbman.missingShots(shots).shot);
    else
        names = {};
    end
    if ~isempty(names)
        [taken, failed] = gbman.shots(langs{k}, shots, names, 'Part', part);
        fprintf('make_manual: part %d of %d of the screenshots in %s, %d taken, %d failed\n', part, shots, ...
            numel(taken), numel(failed));
    end
    if ~isempty(given.Part)
        continue
    end
    files{k} = gbman.build(langs{k}, outDir, 'Shots', shots, options{:});
    fprintf('make_manual: %s written\n', files{k}.html);
    if ~isempty(files{k}.missing)
        M = gbman.missingShots(shots);
        warning('gbman:shot', 'No image yet:%s', sprintf('\n%s: %s', [M.shot, M.reason]'));
    end
end
files = [files{:}];
end
