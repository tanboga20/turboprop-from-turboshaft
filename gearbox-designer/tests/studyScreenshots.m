function [files, example] = studyScreenshots(app, folder, lang)
%STUDYSCREENSHOTS The five views of the README, as PNGs of the app window.
%   files = studyScreenshots(app, folder) writes into folder (made when missing) five
%   screenshots (exportScreenshot), each at the size of app's window, each view the page of its
%   own tool, opened from the menu (openTool). studyScreenshots(app, folder, lang) puts the
%   window into lang, 'tr' or 'en', first; without it the window keeps its language. The first
%   four are of the GearboxDesigner window app, which must hold the current result of a
%   successful calculation:
%     1_result.png         Tasarım sonucu: the selected design and the lightest design for
%                          each planet count
%     2_view_3d.png        3B görünüm ve hareket
%     3_steps.png          Hesap adımları at the first stage's entry (stage1), its formulas
%                          drawn
%     4_fea.png            FEA sonuçları: the analyses of the example of the fifth view, as
%                          they come with the app (make_fea_results)
%   The fifth is of a second hidden window, opened here at the size of the first and deleted
%   after the shot, which holds the free run of an example of the library:
%     5_arrangements.png   Düzen karşılaştırma after the free run of the example
%                          (screenshotExample): the example entered (applyExample),
%                          architecture 'auto' and axis_layout 'any', as the free run of
%                          the validation enters it, then computed
%   and returns their paths in this order. The pages of the outputs (Rapor, MATLAB
%   betiği) are never shown, as they name the output folder. The chunks in which
%   exportapp writes the time of the shot and the software's name (tIME, tEXt) are
%   dropped, so the files hold no date; the pixel data and every other chunk stay as
%   written. The window app keeps the last view of the four.
%   [files, example] = studyScreenshots(...) also returns the id of the example of the
%   fifth view.
%
%   Shared helper of AcceptanceTest and make_screenshots (not a test itself).

if nargin < 3 || isempty(lang)
    lang = app.Lang;
end
res = app.Result;
if isempty(res) || ~res.ok || resultsStale(app)
    error('studyScreenshots:result', ['The window holds no current result of a ' ...
        'successful calculation: enter a design and compute it first.']);
end
if ~isfolder(folder)
    mkdir(folder);
end
names = {'1_result.png', '2_view_3d.png', '3_steps.png', '4_fea.png', '5_arrangements.png'};
files = fullfile(folder, names);
if ~strcmp(app.Lang, lang)
    setLanguage(app, lang);
end
openTool(app, 'design.result');
shootWindow(app, files{1});
openTool(app, 'design.view');
shootWindow(app, files{2});
openTool(app, 'design.trace');
showTraceStep(app, find(strcmp({res.trace.id}, 'stage1')));
shootWindow(app, files{3});
openTool(app, 'design.fea');
example = screenshotExample();
chooseEngine(toolPage(app, 'design.fea'), example);
shootWindow(app, files{4});
other = GearboxDesigner('Visible', 'off');
closer = onCleanup(@() delete(other));
other.UIFigure.Position = app.UIFigure.Position;
setLanguage(other, lang);
applyExample(other, example);
setValue(other, 'architecture', 'auto');
setValue(other, 'axis_layout', 'any');
compute(other);
if isempty(other.Result) || ~any(strcmp({other.Result.candidates.status}, 'ranked'))
    error('studyScreenshots:example', 'The free run of the example %s ranked no architecture.', example);
end
openTool(other, 'design.arch');
shootWindow(other, files{5});
end

function id = screenshotExample()
% The example of the fifth view: of the examples of data/validation.csv whose free run
% ranked an architecture (its row n_ranked at least 1), the first in the order of the
% example library (gbd.lib.examples, the examples with a name).
root = fileparts(fileparts(mfilename('fullpath')));
V = gbd.lib.readLibrary(fullfile(root, 'data', 'validation.csv'), ...
    {'stage', 'published', 'app', 'deviation_pct', 'pass'});
ranked = V.example(V.run == "free" & V.quantity == "n_ranked" & V.app >= 1);
E = gbd.lib.examples();
order = unique(E.example(E.param == "name_tr"), 'stable');
order = order(ismember(order, ranked));
if isempty(order)
    error('studyScreenshots:example', 'No example of data/validation.csv has a free run that ranked an architecture.');
end
id = char(order(1));
end
