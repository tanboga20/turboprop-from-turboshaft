function [files, shown] = figures(res, folder, lang)
%FIGURES Figures of a gbd.run result, as PNG files.
%   files = gbd.report.figures(res, folder)
%   files = gbd.report.figures(res, folder, lang)    lang 'tr' (default) or 'en'
%   [files, shown] = gbd.report.figures(...)
%   names = gbd.report.figures(res)
%
%   Writes into folder (made when missing) each figure the result has the data for:
%     gearbox_3d.png      the selected design in 3-D (gbd.viz.drawM1) with its tooth
%                         counts, modules, centre distance and mass; needs res.R.best
%     mass_breakdown.png  the parts of the trace entry 'mass' against the mass limit
%                         m_max, rough estimates marked, each with its share
%     safety_factors.png  the safety factors of the trace entries stage1, stage2,
%                         layout.shafts and layout.bearings, each against its minimum:
%                         their '>=' checks whose quantity is dimensionless ('–' by
%                         the unit rule the HTML report labels the checks with, unitOf)
%   These three names are removed from folder first, so no figure of an earlier run
%   stays next to the new ones; nothing else in folder is touched. The mass and safety
%   figures read the calculation trace, so their numbers are those of the HTML report.
%   A failed run gets what its trace allows: the run stopped by the mass limit has the
%   mass and safety figures of the lightest design but no 3-D view, a run stopped
%   before M1 has none. Missing data is never an error.
%   Without a folder nothing is written: names lists the figures res has the data for
%   (cell row of the names above, in their order; empty when there is nothing to draw),
%   as the app offers its Figures button by it.
%   files lists the files written (cell row of paths). shown holds the data drawn:
%   shown.mass_breakdown (name, label, mass in kg, rough) and shown.safety_factors
%   (group, quantity, value, limit, pass), each empty when its figure is not written.
%   Every number carries its unit; the fixed texts come from the texts table of
%   gbd.report (fig_*, part_*, group_*).

if nargin < 3
    lang = 'tr';
end
lang = checkLang(lang);
T = texts(lang);
names = {'gearbox_3d.png', 'mass_breakdown.png', 'safety_factors.png'};
shown = struct('mass_breakdown', massRows(traceEntry(res, 'mass'), T), 'safety_factors', safetyRows(res));
drawn = [~isempty(res.R) && isfield(res.R, 'best') && ~isempty(res.R.best), ...
    ~isempty(shown.mass_breakdown), ~isempty(shown.safety_factors)];
if nargin < 2
    files = names(drawn);
    return
end
if ~isfolder(folder)
    mkdir(folder);
end
for k = 1:numel(names)
    if isfile(fullfile(folder, names{k}))
        delete(fullfile(folder, names{k}));
    end
end
files = cell(1, 0);
if drawn(1)
    files{end + 1} = gearbox3d(res.R.best, fullfile(folder, names{1}), T);
end
if drawn(2)
    files{end + 1} = massBreakdown(shown.mass_breakdown, traceEntry(res, 'mass'), res.ok, ...
        fullfile(folder, names{2}), T);
end
if drawn(3)
    files{end + 1} = safetyFactors(shown.safety_factors, res.ok, fullfile(folder, names{3}), T);
end
end

% ---------------------------------------------------------------- figures

function file = gearbox3d(L, file, T)
[fig, cleanup] = newFigure([1280 860]); %#ok<ASGLU> closes the figure
lay = tiledlayout(fig, 1, 1, 'Padding', 'tight');
ax = nexttile(lay);
p = gbd.viz.drawM1(ax, L);
camzoom(ax, 1.25);
t = L.t;
title(lay, {T.fig_view_title, sprintf(T.fig_view_line, t.z1, t.z2, numText(L.s1.mn), L.s1.g.a, ...
    t.zs, t.zp, t.zr, t.N, numText(L.s2.m), L.mass.total)}, 'FontSize', 12);
legend(ax, [p.pinion, p.gear, p.sun, p.planet, p.ring, p.carrier, p.shaft], ...
    {T.fig_pinion, T.fig_gear, T.fig_sun, sprintf(T.fig_planets, t.N), T.fig_ring, T.fig_carrier, ...
    T.fig_shafts}, 'Location', 'northeast', 'FontSize', 11, 'Box', 'off');
text(ax, p.input(1) - 25, p.input(2), p.input(3), T.fig_from_turbine, 'HorizontalAlignment', 'right', ...
    'FontSize', 11, 'Color', [0.35 0.38 0.44]);
text(ax, p.output(1), p.output(2), p.output(3) - 15, T.fig_to_propeller, 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'top', 'FontSize', 11, 'Color', [0.35 0.38 0.44]);
exportgraphics(fig, file, 'Resolution', 150);
end

function file = massBreakdown(parts, e, ok, file, T)
m = [parts.mass];
rough = [parts.rough];
total = e.outputs.value{strcmp(e.outputs.name, 'm_total')};
c = e.checks(strcmp({e.checks.quantity}, 'm_total'));
n = numel(m);

[fig, cleanup] = newFigure([1180 700]); %#ok<ASGLU> closes the figure
ax = axes(fig, 'Position', [0.36 0.10 0.58 0.76]);
hold(ax, 'on');
y = 1:n;
h = [bars(ax, y(~rough), m(~rough), [0.27 0.50 0.75]), bars(ax, y(rough), m(rough), [0.85 0.65 0.25])];
words = {T.fig_from_dimensions, T.fig_rough_estimate};
for k = 1:n
    text(ax, m(k) + 0.01 * max(m), y(k), sprintf('%.2f kg (%.1f %%)', m(k), 100 * m(k) / total), ...
        'VerticalAlignment', 'middle', 'FontSize', 10.5);
end
labels = arrayfun(@(r) sprintf('%s (%s)', r.label, r.name), parts, 'UniformOutput', false);
set(ax, 'YDir', 'reverse', 'YTick', y, 'YTickLabel', labels, 'TickLabelInterpreter', 'none', ...
    'FontSize', 11, 'Box', 'off');
ylim(ax, [0.4, n + 0.6]);
xlim(ax, [0, 1.32 * max(m)]);
grid(ax, 'on');
ax.YGrid = 'off';
xlabel(ax, T.fig_mass_axis);
verdict = T.fig_mass_over;
if ~isempty(c) && all([c.pass])
    verdict = T.fig_mass_kept;
end
limitText = '';
if ~isempty(c)
    limitText = sprintf(T.fig_mass_limit, c(1).limit, verdict);
end
title(ax, sprintf(T.fig_mass_title, total, limitText), 'FontWeight', 'normal', 'FontSize', 13);
subtitle(ax, {designNote(ok, T), T.fig_mass_note}, 'FontSize', 10.5, 'Color', [0.35 0.38 0.44]);
legend(ax, h(isgraphics(h)), words(isgraphics(h)), 'Location', 'southeast', 'Box', 'off');
hold(ax, 'off');
exportgraphics(fig, file, 'Resolution', 150);
end

function file = safetyFactors(rows, ok, file, T)
% One axes: the checks of each group under its heading, in trace order.
groups = unique({rows.group}, 'stable');
n = numel(rows);
y = zeros(1, n);                        % bar positions, a heading row above each group
heads = zeros(1, numel(groups));
at = 0;
for g = 1:numel(groups)
    at = at + 1.3;
    heads(g) = at;
    k = find(strcmp({rows.group}, groups{g}));
    y(k) = at + (1:numel(k));
    at = at + numel(k);
end
xmax = 1.18 * max([[rows.value], [rows.limit]]);
pass = [rows.pass];

screen = get(groot, 'ScreenSize');
[fig, cleanup] = newFigure([1180, min(170 + 22 * (at + 1), screen(4) - 80)]); %#ok<ASGLU>
ax = axes(fig, 'Position', [0.12 0.08 0.84 0.82]);
hold(ax, 'on');
h = [bars(ax, y(pass), [rows(pass).value], [0.18 0.60 0.40]), ...
     bars(ax, y(~pass), [rows(~pass).value], [0.80 0.22 0.18]), gobjects(1)];
for k = 1:n
    h(3) = plot(ax, [rows(k).limit, rows(k).limit], y(k) + [-0.42, 0.42], 'k-', 'LineWidth', 2);
    text(ax, rows(k).value + 0.01 * xmax, y(k), sprintf('%.2f', rows(k).value), ...
        'VerticalAlignment', 'middle', 'FontSize', 10);
end
for g = 1:numel(groups)
    text(ax, 0, heads(g), T.(['group_' strrep(groups{g}, '.', '_')]), 'FontWeight', 'bold', ...
        'FontSize', 11, 'VerticalAlignment', 'middle', 'HorizontalAlignment', 'left');
end
set(ax, 'YDir', 'reverse', 'YTick', y, 'YTickLabel', {rows.quantity}, 'TickLabelInterpreter', 'none', ...
    'FontSize', 10.5, 'Box', 'off');
xlim(ax, [0, xmax]);
ylim(ax, [0.6, at + 0.6]);
grid(ax, 'on');
ax.YGrid = 'off';
xlabel(ax, T.fig_safety_axis);
words = {T.fig_value_pass, T.fig_value_fail, T.fig_minimum};
legend(ax, h(isgraphics(h)), words(isgraphics(h)), 'Location', 'northeast', 'Box', 'off');
title(ax, T.fig_safety_title, 'FontWeight', 'normal', 'FontSize', 13);
subtitle(ax, designNote(ok, T), 'FontSize', 10.5, 'Color', [0.35 0.38 0.44]);
hold(ax, 'off');
exportgraphics(fig, file, 'Resolution', 150);
end

% ---------------------------------------------------------------- data

function e = traceEntry(res, id)
% The trace entry with this id, or [].
e = [];
if ~isempty(res.trace)
    k = find(strcmp({res.trace.id}, id), 1);
    if ~isempty(k)
        e = res.trace(k);
    end
end
end

function parts = massRows(e, T)
% The parts of the mass entry e ([] when there is none): its outputs m_* in kg but the
% total, in trace order, with their label; the housing, accessory drives and misc
% parts are the rough estimates.
parts = struct('name', {}, 'label', {}, 'mass', {}, 'rough', {});
if isempty(e)
    return
end
for k = 1:height(e.outputs)
    name = e.outputs.name{k};
    if startsWith(name, 'm_') && ~strcmp(name, 'm_total') && strcmp(e.outputs.unit{k}, 'kg')
        label = name;
        if isfield(T, ['part_' name])
            label = T.(['part_' name]);
        end
        parts(end + 1) = struct('name', name, 'label', label, 'mass', e.outputs.value{k}, ...
            'rough', any(strcmp(name, {'m_housing', 'm_accessory', 'm_misc'}))); %#ok<AGROW>
    end
end
end

function rows = safetyRows(res)
% The '>=' checks of the stage, shaft and bearing entries whose quantity is
% dimensionless (unitOf gives '–'), in trace order.
rows = struct('group', {}, 'quantity', {}, 'value', {}, 'limit', {}, 'pass', {});
for id = {'stage1', 'stage2', 'layout.shafts', 'layout.bearings'}
    e = traceEntry(res, id{1});
    if isempty(e)
        continue
    end
    for c = reshape(e.checks, 1, [])
        if strcmp(c.op, '>=') && strcmp(unitOf(e, c.quantity), '–')
            rows(end + 1) = struct('group', id{1}, 'quantity', c.quantity, 'value', c.value, ...
                'limit', c.limit, 'pass', c.pass); %#ok<AGROW>
        end
    end
end
end

% ---------------------------------------------------------------- helpers

function h = bars(ax, y, x, col)
% Horizontal bars at the positions y, or a placeholder when there are none.
h = gobjects(1);
if ~isempty(y)
    h = barh(ax, y, x, 0.6, 'FaceColor', col, 'EdgeColor', 'none');
end
end

function [fig, cleanup] = newFigure(sizePx)
fig = figure('Visible', 'off', 'Units', 'pixels', 'Position', [0 0 sizePx], 'Color', 'w', ...
    'HandleVisibility', 'off');
cleanup = onCleanup(@() close(fig));
end

function s = numText(x)
% A number with a decimal point, as short as it is exact to six significant digits.
s = sprintf('%.6g', x);
end

function s = designNote(ok, T)
% Which design the figure shows.
if ok
    s = T.fig_selected;
else
    s = T.fig_trace_design;
end
end
