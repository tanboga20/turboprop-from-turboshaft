function files = make_screenshots()
%MAKE_SCREENSHOTS Make the screenshots of the front page and of docs again (docs/screenshots).
%   make_screenshots adds the repository folders to the path (gbd_setup), opens the app
%   window hidden, 1440 x 800 pixels on every computer, enters the first example of the front page,
%   the PT6A (applyExample), and computes it. Then the test's helper (studyScreenshots) writes its
%   five views in Turkish into docs/screenshots/tr and in English into docs/screenshots/en, and
%   morePages three more of the same design:
%     6_audit.png       Tam denetim after the quick check
%     7_drawings.png    Teknik resimler, the sheet of the planet carrier in the window's language
%     8_route.png       Üretim rotası of the first part
%   Pictures of an earlier version that stand in docs/screenshots are deleted. The result, the
%   steps and the FEA results are those of the app as it is, so renew the data of the FEA page
%   (make_fea_results) first. It takes a few minutes. Look at the images before committing them:
%   none may show a folder of this computer or a user name. The drawing's title block shows the day.
%   The screen needs at least 1440 x 900 pixels: on a smaller one the window does not fit and the
%   pictures would be cut, so make_screenshots stops before it writes anything.
%   files = make_screenshots() also returns the paths of the sixteen files.

screen = get(groot, 'ScreenSize');
if screen(3) < 1440 || screen(4) < 900
    error('make_screenshots:screen', ['The screen has %.0f x %.0f pixels. make_screenshots needs at least ' ...
        '1440 x 900, because the pictures would be cut on a smaller one.'], screen(3), screen(4));
end
root = fileparts(fileparts(mfilename('fullpath')));
gbd_setup();
folder = fullfile(root, 'docs', 'screenshots');
app = GearboxDesigner('Visible', 'off');
closer = onCleanup(@() delete(app));
app.UIFigure.Position(3:4) = [1440 800];
app.FolderFcn = @(varargin) 'C:\Designs\PT6A';               % shown on the pages, nothing is written there
chooseOutputFolder(app);
applyExample(app, 'pt6a_1971');
compute(app);
checkDesign(app, 'fast');
written = {};
for lang = {'tr', 'en'}
    to = fullfile(folder, lang{1});
    written = [written, studyScreenshots(app, to, lang{1}), morePages(app, to)]; %#ok<AGROW>
end
old = dir(fullfile(folder, '*.png'));                       % one language in one folder, before 1.0.0
cellfun(@delete, fullfile(folder, {old.name}));
fprintf('make_screenshots: %s written to docs/screenshots\n', ...
    strjoin(strrep(written, [folder filesep], ''), ', '));
if nargout > 0
    files = written;
end
end

function files = morePages(app, folder)
% The three views beside those of studyScreenshots, in the language of the window.
pages = {'design.audit', 'cad.drawings', 'production.route'};
files = fullfile(folder, {'6_audit.png', '7_drawings.png', '8_route.png'});
for k = 1:numel(pages)
    openTool(app, pages{k});
    if strcmp(pages{k}, 'cad.drawings')
        P = toolPage(app, pages{k});
        setSheetLanguage(P, app.Lang);
        sheets = list(gbd.tools.cad.DrawingState.of(P.Ctx), P.Ctx);
        choose(P, sheets(find(contains({sheets.partId}, 'carrier'), 1)).id);
    end
    drawnow;
    shootWindow(app, files{k});
end
end
