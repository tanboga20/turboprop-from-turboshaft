function files = studyScreenshots(app, folder)
%STUDYSCREENSHOTS The four views of the README, as PNGs of the app window.
%   files = studyScreenshots(app, folder) writes into folder (made when missing) four
%   screenshots of the GearboxDesigner window app (exportScreenshot), which must hold
%   the current result of a successful run of the study (enterStudy, then compute), at
%   the window's own size and in its language (Turkish as it opens), the inputs on the
%   left in each:
%     1_inputs_summary.png   the Özet tab: the selected design and the lightest design
%                            for each planet count
%     2_view_3d.png          the 3B görünüm tab
%     3_trace.png            the Hesap izi tab at the first stage's entry (stage1), its
%                            formulas drawn
%     4_fea_t700.png         the FEA (T700) tab at FE-06, with the figure the app draws
%   and returns their paths in this order. The Çıktılar tab is never shown, as it names
%   the output folder. The chunks in which exportapp writes the time of the shot and
%   the software's name (tIME, tEXt) are dropped, so the files hold no date; the pixel
%   data and every other chunk stay as written. The window keeps the last view.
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
    error('studyScreenshots:fea', 'The FEA (T700) tab lists no FE-06: the engine is not study_t700.');
end
if ~isfolder(folder)
    mkdir(folder);
end
names = {'1_inputs_summary.png', '2_view_3d.png', '3_trace.png', '4_fea_t700.png'};
files = fullfile(folder, names);
app.TabGroup.SelectedTab = app.SummaryTab;
shoot(app, files{1});
app.TabGroup.SelectedTab = app.ViewTab;
shoot(app, files{2});
app.TabGroup.SelectedTab = app.TraceTab;
showTraceStep(app, find(strcmp({res.trace.id}, 'stage1')));
shoot(app, files{3});
app.TabGroup.SelectedTab = app.FeaTab;
showFeaItem(app, fe06.NodeData);
shoot(app, files{4});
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
