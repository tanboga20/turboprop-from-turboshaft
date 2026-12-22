function [file, info] = drawFigure(id, D, lang, file)
%DRAWFIGURE A figure of the FEA (T700) tool drawn from the data files of the set.
%   [file, info] = gbd.fea.drawFigure(id, D, lang, file)
%
%   Draws the figure of item id, 'FE-06' or 'FE-10', into the PNG file as the drawing
%   specification in its figure_source describes it, from the CSV files under
%   D.folder/data alone (gbd.fea.load gives D). These are the earlier project's comma-
%   separated files (three with CRLF line ends), read with a comma and a decimal point.
%     FE-06  the planetary stage: the mesh bands as strips, the case modes (grey), the
%            planet modes above 1000 Hz (orange), the mesh frequency 1x, 2x and 3x over
%            the speed and the steady speed range 90-101 % (the left panel of the
%            stored Campbell diagram, dy_plots.m:13-27)
%     FE-10  the first-stage gear web: the 1x mesh band widened by n times the gear's
%            rotation frequency per number of nodal diameters n, the bare web's modes
%            up to 16 kHz (filled out of plane, open in plane; red in the band) and the
%            step 2.8 3-D model values as crosses
%   The checks of the specification run first: FE-06 counts the case modes inside the
%   planetary bands (9 / 25 / 46, no widening) and between the speed limits 0.90 and
%   1.01 x h x f_mesh (3 / 11 / 16); FE-10 requires the modes with inband1 = 1 to be the
%   13 rows h = 1 of web_bare_inband.csv (f, n and out_of_plane = oop), 8 of them out of
%   plane with n = 0 to 7. The axis and legend texts come from data/strings
%   (fea_fe06_*, fea_fe10_*), the tick labels are in the number format of lang (TR
%   12.000, EN 12,000). The figure is hidden, 720 x 560 pixels, written with
%   exportgraphics at 110 dpi and closed again.
%   info: xlabel, ylabel, legend (its texts in order), yticklabels, check (FE-06 bands
%   and steady, FE-10 inband, oop and n_oop) and marks (FE-06 grey and orange lines and
%   ytop, the top of the frequency axis; FE-10 circles, red circles and crosses).
%   Error gbd:fea:data for another id or data that fail the checks; gbd:ui:lang.

T = gbd.ui.str(lang);                                   % gbd:ui:lang for another language
switch char(id)
    case 'FE-06'
        info = planetaryStage(D.folder, T, lang, file);
    case 'FE-10'
        info = gearWeb(D.folder, T, lang, file);
    otherwise
        error('gbd:fea:data', 'drawFigure: no figure is drawn for %s (only FE-06 and FE-10).', char(id));
end
end

% ---------------------------------------------------------------- the figures

function info = planetaryStage(folder, T, lang, file)
C = readData(folder, 'step36', 'case_modes.csv');
P = readData(folder, 'step36', 'planet_modes.csv');
B = readData(folder, 'step36', 'mesh_bands.csv');
B = sortrows(B(strcmp(B.stage, 'planetary'), :), 'h');
check = struct('bands', arrayfun(@(j) nnz(C.f >= B.f_lo(j) & C.f <= B.f_hi(j)), 1:height(B)), ...
    'steady', arrayfun(@(j) nnz(C.f >= 0.90 * B.h(j) * B.f_mesh(j) & C.f <= 1.01 * B.h(j) * B.f_mesh(j)), ...
    1:height(B)));
if ~isequal(check, struct('bands', [9 25 46], 'steady', [3 11 16]))
    error('gbd:fea:data', ['drawFigure FE-06: data/step36/case_modes.csv has %s modes in the planetary ' ...
        'bands and %s between the speed limits, not 9 / 25 / 46 and 3 / 11 / 16.'], ...
        mat2str(check.bands), mat2str(check.steady));
end
ytop = 1.15 * max(B.f_hi);
fc = C.f(C.f <= ytop);
fp = P.f(P.f > 1000 & P.f <= ytop);
c = colors();
[fig, cleanup] = newFigure(); %#ok<ASGLU> closes the figure
ax = axes(fig);
hold(ax, 'on');
strip = gobjects(1, height(B));
for j = 1:height(B)
    strip(j) = patch(ax, [0 110 110 0], [B.f_lo(j) B.f_lo(j) B.f_hi(j) B.f_hi(j)], c.blue, ...
        'FaceAlpha', 0.18, 'EdgeColor', 'none');
end
grey = plot(ax, across(numel(fc), [0 110]), across(fc), 'Color', c.grey, 'LineWidth', 0.5);
planet = plot(ax, across(numel(fp), [0 110]), across(fp), 'Color', c.orange, 'LineWidth', 1.5);
mesh = gobjects(1, height(B));
styles = {'-', '--', ':'};
for j = 1:height(B)
    mesh(j) = plot(ax, [0 110], B.h(j) * B.f_mesh(j) * [0 1.10], styles{j}, 'Color', c.blue, 'LineWidth', 2);
end
steady = plot(ax, [90 90 NaN 101 101], [0 ytop NaN 0 ytop], 'k:', 'LineWidth', 1);
xlim(ax, [0 110]);
ylim(ax, [0 ytop]);
ax.XTick = 0:10:110;
legendTexts = arrayfun(@(j) T.(sprintf('fea_fe06_legend%d', j)), 1:7, 'UniformOutput', false);
info = finish(ax, T.fea_fe06_xlabel, T.fea_fe06_ylabel, [grey, planet, mesh, strip(1), steady], ...
    legendTexts, lang, file);
info.check = check;
info.marks = struct('grey', numel(fc), 'orange', numel(fp), 'ytop', ytop);
end

function info = gearWeb(folder, T, lang, file)
W = readData(folder, 'step36', 'web_bare_modes.csv');
I = readData(folder, 'step36', 'web_bare_inband.csv');
B = readData(folder, 'step36', 'mesh_bands.csv');
B = B(strcmp(B.stage, 'first'), :);
X = readData(folder, 'tests', 'step36_test_cases.csv');
inband = sortrows(W(W.inband1 == 1, {'f', 'n', 'out_of_plane'}), {'n', 'f'});
listed = sortrows(I(I.h == 1, {'f', 'n', 'oop'}), {'n', 'f'});
check = struct('inband', height(listed), 'oop', nnz(listed.oop), 'n_oop', sort(listed.n(listed.oop == 1))');
same = height(inband) == height(listed) && isequal(inband.f, listed.f) && isequal(inband.n, listed.n) ...
    && isequal(inband.out_of_plane, listed.oop);
if ~same || ~isequal(check, struct('inband', 13, 'oop', 8, 'n_oop', 0:7)) || height(B) ~= 1
    error('gbd:fea:data', ['drawFigure FE-10: the %d modes with inband1 = 1 of data/step36/web_bare_modes.csv ' ...
        'are not the 13 rows h = 1 of data/step36/web_bare_inband.csv (%d), 8 of them out of plane ' ...
        'with n = 0 to 7.'], height(inband), height(listed));
end
M = W(W.f <= 16000, :);
X = X(strcmp(X.tc, 'TC94') & ~cellfun(@isempty, regexp(X.quantity, '^f_n\d+$', 'once')), :);
c = colors();
[fig, cleanup] = newFigure(); %#ok<ASGLU> closes the figure
ax = axes(fig);
hold(ax, 'on');
band = gobjects(1, 9);
for n = 0:8
    lo = B.f_lo - n * B.widen_per_n;
    hi = B.f_hi + n * B.widen_per_n;
    band(n + 1) = patch(ax, n + [-0.3 0.3 0.3 -0.3], [lo lo hi hi], c.blue, 'FaceAlpha', 0.15, 'EdgeColor', 'none');
end
circles = @(rows, color, face) plot(ax, M.n(rows), M.f(rows), 'o', 'LineStyle', 'none', 'MarkerSize', 6, ...
    'MarkerEdgeColor', color, 'MarkerFaceColor', face);
oop = M.out_of_plane == 1;
in = M.inband1 == 1;
outPlane = circles(oop & ~in, c.orange, c.orange);
inPlane = circles(~oop & ~in, c.orange, 'none');
family = circles(oop & in, c.red, c.red);
circles(~oop & in, c.red, 'none');
cross = plot(ax, str2double(extractAfter(X.quantity, 'f_n')), X.expected, 'kx', 'LineStyle', 'none', ...
    'MarkerSize', 8, 'LineWidth', 1.2);
xlim(ax, [-0.5 8.5]);
ylim(ax, [0 16000]);
ax.XTick = 0:8;
legendTexts = arrayfun(@(j) T.(sprintf('fea_fe10_legend%d', j)), 1:5, 'UniformOutput', false);
info = finish(ax, T.fea_fe10_xlabel, T.fea_fe10_ylabel, [outPlane, inPlane, family, band(1), cross], ...
    legendTexts, lang, file);
info.check = check;
info.marks = struct('circles', height(M), 'red', nnz(in), 'crosses', height(X));
end

% ---------------------------------------------------------------- helpers

function info = finish(ax, xtext, ytext, marks, legendTexts, lang, file)
% Labels, ticks every 2 kHz in the format of lang, grid and the legend under the axes;
% then the PNG. The texts as written (no TeX: they hold '%' and '_').
ax.YTick = 0:2000:ax.YLim(2);
ticks = arrayfun(@(v) gbd.ui.fmt(v, lang), ax.YTick, 'UniformOutput', false);
ax.YTickLabel = ticks;
ax.FontSize = 10;
grid(ax, 'on');
box(ax, 'on');
xlabel(ax, xtext, 'Interpreter', 'none');
ylabel(ax, ytext, 'Interpreter', 'none');
legend(ax, marks, legendTexts, 'Location', 'southoutside', 'NumColumns', 2, 'Interpreter', 'none', ...
    'FontSize', 9);
exportgraphics(ax.Parent, file, 'Resolution', 110);
info = struct('xlabel', xtext, 'ylabel', ytext, 'legend', {legendTexts}, 'yticklabels', {ticks});
end

function t = readData(folder, varargin)
% A data file of the set under data/: a comma and a decimal point, the first row the head.
t = readtable(fullfile(folder, 'data', varargin{:}), 'FileType', 'text', 'Delimiter', ',', ...
    'DecimalSeparator', '.');
end

function v = across(f, ends)
% Horizontal lines at the frequencies f as one line with gaps: across(f) gives its y,
% across(numel(f), [x0 x1]) its x.
if nargin == 1
    v = reshape([f(:) f(:) nan(numel(f), 1)].', 1, []);
else
    v = repmat([ends NaN], 1, f);
end
end

function [fig, cleanup] = newFigure()
% A hidden figure of 720 x 560 pixels, closed when cleanup goes (as gbd.report.figures).
fig = figure('Visible', 'off', 'Units', 'pixels', 'Position', [0 0 720 560], 'Color', 'w', ...
    'HandleVisibility', 'off');
cleanup = onCleanup(@() close(fig));
end

function c = colors()
% The colours of the earlier project's plots (dy_plots.m:10, 30).
c = struct('blue', [0.15 0.35 0.65], 'grey', [0.75 0.75 0.75], 'orange', [0.80 0.45 0.10], ...
    'red', [0.80 0.10 0.10]);
end
