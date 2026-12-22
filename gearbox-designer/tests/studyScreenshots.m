function [files, example] = studyScreenshots(app, folder)
%STUDYSCREENSHOTS The five views of the README, as PNGs of the app window.
%   files = studyScreenshots(app, folder) writes into folder (made when missing) five
%   screenshots (exportScreenshot), each at the window's own size and in its language
%   (Turkish as it opens), each view the page of its own tool, opened from the menu
%   (openTool). The first four are of the GearboxDesigner window app, which must hold the
%   current result of a successful run of the study (enterStudy, then compute):
%     1_inputs_summary.png   Tasarım sonucu: the selected design and the lightest design
%                            for each planet count
%     2_view_3d.png          3B görünüm ve hareket
%     3_trace.png            Hesap izi at the first stage's entry (stage1), its formulas
%                            drawn
%     4_fea_t700.png         FEA (T700) at FE-06, with the figure the app draws
%   The fifth is of a second hidden window, opened here at the default size and deleted
%   after the shot, which holds the free run of an example of the library:
%     5_architectures.png    Mimari karşılaştırma after the free run of the example
%                            (screenshotExample): the example entered (applyExample),
%                            architecture 'auto' and axis_layout 'any', as the free run of
%                            the validation enters it, then computed
%   and returns their paths in this order. The pages of the outputs (Rapor, MATLAB
%   betiği) are never shown, as they name the output folder. The chunks in which
%   exportapp writes the time of the shot and the software's name (tIME, tEXt) are
%   dropped, so the files hold no date; the pixel data and every other chunk stay as
%   written. The window app keeps the last view of the four.
%   [files, example] = studyScreenshots(...) also returns the id of the example of the
%   fifth view.
%
%   Shared helper of AcceptanceTest and make_screenshots (not a test itself).

res = app.Result;
if isempty(res) || ~res.ok || resultsStale(app)
    error('studyScreenshots:result', ['The window holds no current result of a ' ...
        'successful run: enter the study and compute it first.']);
end
nodes = app.FeaTree.Children;
fe06 = nodes(contains({nodes.Text}, 'FE-06'));
if numel(fe06) ~= 1
    error('studyScreenshots:fea', 'The FEA (T700) page lists no FE-06: the engine is not study_t700.');
end
if ~isfolder(folder)
    mkdir(folder);
end
names = {'1_inputs_summary.png', '2_view_3d.png', '3_trace.png', '4_fea_t700.png', ...
    '5_architectures.png'};
files = fullfile(folder, names);
openTool(app, 'design.result');
shoot(app, files{1});
openTool(app, 'design.view');
shoot(app, files{2});
openTool(app, 'design.trace');
showTraceStep(app, find(strcmp({res.trace.id}, 'stage1')));
shoot(app, files{3});
openTool(app, 'design.fea');
showFeaItem(app, fe06.NodeData);
shoot(app, files{4});
example = screenshotExample();
other = GearboxDesigner('Visible', 'off');
closer = onCleanup(@() delete(other));
applyExample(other, example);
setValue(other, 'architecture', 'auto');
setValue(other, 'axis_layout', 'any');
compute(other);
if isempty(other.Result) || ~any(strcmp({other.Result.candidates.status}, 'ranked'))
    error('studyScreenshots:example', 'The free run of the example %s ranked no architecture.', example);
end
openTool(other, 'design.arch');
shoot(other, files{5});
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

function shoot(app, file)
% The window as a PNG, without the chunks that hold the time and the software's name.
exportScreenshot(app, file);
bytes = readBytes(file);
keep = true(size(bytes));
k = 9;                                              % after the signature
while k + 7 <= numel(bytes)
    n = double(bytes(k:k + 3)) * [2^24; 2^16; 2^8; 1];
    if any(strcmp(char(bytes(k + 4:k + 7)), {'tIME', 'tEXt', 'zTXt', 'iTXt'}))
        keep(k:k + 11 + n) = false;                 % length, type, data and CRC
    end
    k = k + 12 + n;
end
fid = fopen(file, 'w');
closer = onCleanup(@() fclose(fid));
fwrite(fid, bytes(keep), 'uint8');
end

function b = readBytes(file)
fid = fopen(file, 'r');
closer = onCleanup(@() fclose(fid));
b = fread(fid, Inf, '*uint8').';
end
