function [files, shown] = figures(res, folder, lang)
%FIGURES Figures of a gbd.run result, as PNG files.
%   files = gbd.report.figures(res, folder)
%   files = gbd.report.figures(res, folder, lang)    lang 'tr' (default) or 'en'
%   [files, shown] = gbd.report.figures(...)
%   names = gbd.report.figures(res)
%
%   Writes into folder (made when missing) each figure the result has the data for:
%     gearbox_3d.png      the selected design of the architecture shown (res.arch) in
%                         3-D, drawn by the draw of its entry in the catalog of the run
%                         (res.catalog, gbd.arch.catalog), with a legend of its parts
%                         and the labels of the power flow at the points the drawing
%                         gives; its title the name of the architecture and the line of
%                         its description (tooth counts and modules) with the total
%                         mass; needs res.R.best
%     mass_breakdown.png  the parts of the trace entry 'mass', rough estimates marked,
%                         each with its share of the total
%     safety_factors.png  the safety factors of the trace entries stage1, stage2,
%                         layout.shafts and layout.bearings (an entry the architecture
%                         does not write, such as stage2 of a one-stage architecture,
%                         is left out), each against its minimum: their '>=' checks
%                         whose quantity is dimensionless ('–' by the unit rule the
%                         HTML report labels the checks with, unitOf); each stage under
%                         the heading its trace entry's title begins with (the text
%                         before its colon, in lang: 'Planet kademesi' for the one stage
%                         of M4), the shafts and bearings under their dictionary rows
%     architectures.png   only in an automatic run with a ranked candidate: the total
%                         mass of the selected design of each ranked candidate as a
%                         bar, in the order of the ranking, the shown one marked, the
%                         band of the selection shaded (from the lightest mass up by Δm
%                         of the trace entry arch.select: the candidates within it count
%                         as equally light), and under the title the candidates
%                         screened out or failed with their reasons
%   These four names are removed from folder first, so no figure of an earlier run
%   stays next to the new ones; nothing else in folder is touched. The mass and safety
%   figures read the calculation trace, so their numbers are those of the HTML report.
%   A failed run gets what its trace allows: a run stopped by the minimum axis offset has
%   the mass and safety figures of the lightest design but no 3-D view; one stopped by the
%   pitch line speed limit of a stage the safety factors of its stages alone; a run stopped at
%   its inputs or by the screening, or an automatic run in which no candidate gave a
%   design (its trace ends at the selection, each candidate's entries kept apart), has
%   none. Missing data is never an error.
%   Without a folder nothing is written: names lists the figures res has the data for
%   (cell row of the names above, in their order; empty when there is nothing to draw),
%   as the app offers its Figures button by it.
%   files lists the files written (cell row of paths). shown holds the data drawn:
%   shown.mass_breakdown (name, label, mass in kg, rough), shown.safety_factors
%   (group, heading, quantity, value, limit, pass) and shown.architectures (code, short name,
%   mass in kg, near: within the band; the ranked candidates in their order), each empty
%   when its figure is not written. Numbers have a decimal point and carry their unit;
%   the fixed texts come from the texts table of gbd.report (fig_*, part_*, group_*).

if nargin < 3
    lang = 'tr';
end
lang = checkLang(lang);
T = texts(lang);
names = {'gearbox_3d.png', 'mass_breakdown.png', 'safety_factors.png', 'architectures.png'};
code = '';                                      % the architecture shown, for its own part rows
if isfield(res, 'arch')
    code = char(res.arch);
end
plain = isfield(res, 'params') && gbd.arch.stage.isPlain(res.params);
shown = struct('mass_breakdown', massRows(traceEntry(res, 'mass'), T, code, plain), ...
    'safety_factors', safetyRows(res, lang, T), 'architectures', rankedRows(res, lang));
drawn = [~isempty(res.R) && isfield(res.R, 'best') && ~isempty(res.R.best), ...
    ~isempty(shown.mass_breakdown), ~isempty(shown.safety_factors), ~isempty(shown.architectures)];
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
    files{end + 1} = gearbox3d(res, fullfile(folder, names{1}), T, lang);
end
if drawn(2)
    files{end + 1} = massBreakdown(shown.mass_breakdown, traceEntry(res, 'mass'), res.ok, ...
        fullfile(folder, names{2}), T);
end
if drawn(3)
    files{end + 1} = safetyFactors(shown.safety_factors, res.ok, fullfile(folder, names{3}), T);
end
if drawn(4)
    files{end + 1} = architectures(shown.architectures, res, fullfile(folder, names{4}), T, lang);
end
end

% ---------------------------------------------------------------- figures

function file = gearbox3d(res, file, T, lang)
% The selected design drawn by its architecture, its description in the title: the
% line in lang 'en' holds symbols and numbers only and so writes the decimal point of
% every figure.
L = res.R.best;
a = gbd.arch.byCode(res.catalog, res.arch);
d = a.describe(L, lang);
[fig, cleanup] = newFigure([1280 860]); %#ok<ASGLU> closes the figure
lay = tiledlayout(fig, 1, 1, 'Padding', 'tight');
ax = nexttile(lay);
p = a.draw(ax, L);
camzoom(ax, 1.25);
title(lay, {sprintf(T.fig_view_title, d.name), sprintf(T.fig_view_line, a.describe(L, 'en').line, ...
    sprintf('%.2f', L.mass.total))}, 'FontSize', 12);
legend(ax, p.h, gbd.viz.partTexts(p, lang), 'Location', 'northeast', 'FontSize', 11, 'Box', 'off');
gray = [0.35 0.38 0.44];
text(ax, p.input(1), p.input(2), p.input(3), T.fig_from_turbine, 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'bottom', 'FontSize', 11, 'Color', gray);
text(ax, p.output(1), p.output(2), p.output(3), T.fig_to_propeller, 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'top', 'FontSize', 11, 'Color', gray);
gbd.io.writeAtomic(file, @(tmp) exportgraphics(fig, tmp, 'Resolution', 150));
end

function file = massBreakdown(parts, e, ok, file, T)
m = [parts.mass];
rough = [parts.rough];
total = e.outputs.value{strcmp(e.outputs.name, 'm_total')};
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
labels = arrayfun(@(r) sprintf('%s (%s)', r.label, gbd.ui.sym(r.name, 'plain')), parts, 'UniformOutput', false);
set(ax, 'YDir', 'reverse', 'YTick', y, 'YTickLabel', labels, 'TickLabelInterpreter', 'none', ...
    'FontSize', 11, 'Box', 'off');
ylim(ax, [0.4, n + 0.6]);
xlim(ax, [0, 1.32 * max(m)]);
grid(ax, 'on');
ax.YGrid = 'off';
xlabel(ax, T.fig_mass_axis);
title(ax, sprintf(T.fig_mass_title, total), 'FontWeight', 'normal', 'FontSize', 13);
subtitle(ax, {designNote(ok, T), T.fig_mass_note}, 'FontSize', 10.5, 'Color', [0.35 0.38 0.44]);
legend(ax, h(isgraphics(h)), words(isgraphics(h)), 'Location', 'southeast', 'Box', 'off');
hold(ax, 'off');
gbd.io.writeAtomic(file, @(tmp) exportgraphics(fig, tmp, 'Resolution', 150));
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
    text(ax, 0, heads(g), rows(find(strcmp({rows.group}, groups{g}), 1)).heading, 'FontWeight', 'bold', ...
        'FontSize', 11, 'VerticalAlignment', 'middle', 'HorizontalAlignment', 'left');
end
set(ax, 'YDir', 'reverse', 'YTick', y, 'YTickLabel', cellfun(@(q) gbd.ui.prose(q, 'plain'), ...
    {rows.quantity}, 'UniformOutput', false), 'TickLabelInterpreter', 'none', ...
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
gbd.io.writeAtomic(file, @(tmp) exportgraphics(fig, tmp, 'Resolution', 150));
end

function file = architectures(rows, res, file, T, lang)
% One bar per ranked candidate in the order of the ranking, the shown one first; the
% band of the selection shaded behind; the candidates screened out or failed, with
% their reasons as the run wrote them, under the title.
n = numel(rows);
m = [rows.mass];
e = traceEntry(res, 'arch.select');
band = e.inputs.value{strcmp(e.inputs.name, 'Δm')};
dropped = res.candidates(ismember({res.candidates.status}, {'screened', 'failed'}));
notes = wrapped(T.fig_arch_note, 120, '');
if ~isempty(dropped)
    notes{end + 1} = T.fig_arch_dropped;
    for c = reshape(dropped, 1, [])
        notes = [notes, wrapped(sprintf('- %s: %s', c.code, gbd.ui.prose(gbd.arch.reasonText(c, lang), ...
            'plain')), 120, '    ')]; %#ok<AGROW>
    end
end
top = 90 + 17 * numel(notes);                % title and the lines under it [px]
height = max(130, 56 * n);                   % the bars
[fig, cleanup] = newFigure([1280, top + height + 70]); %#ok<ASGLU> closes the figure
ax = axes(fig, 'Units', 'pixels', 'Position', [300, 60, 620, height]);   % the legend at its right
hold(ax, 'on');
y = 1:n;
h = [bars(ax, y(1), m(1), [0.18 0.60 0.40]), bars(ax, y(2:end), m(2:end), [0.27 0.50 0.75]), ...
    patch(ax, min(m) + [0, band, band, 0], [0.4, 0.4, n + 0.6, n + 0.6], [0.98 0.80 0.35], ...
    'FaceAlpha', 0.45, 'EdgeColor', [0.85 0.60 0.10])];
uistack(h(3), 'bottom');
for k = 1:n
    text(ax, m(k) + 0.01 * max(m), y(k), sprintf('%.2f kg', m(k)), 'VerticalAlignment', 'middle', ...
        'FontSize', 10.5);
end
labels = arrayfun(@(r) gbd.ui.prose(sprintf('%s · %s', r.code, r.short), 'plain'), rows, 'UniformOutput', false);
set(ax, 'YDir', 'reverse', 'YTick', y, 'YTickLabel', labels, 'TickLabelInterpreter', 'none', ...
    'FontSize', 11, 'Box', 'off', 'TitleHorizontalAlignment', 'left');
ylim(ax, [0.4, n + 0.6]);
xlim(ax, [0, 1.3 * max(m)]);
grid(ax, 'on');
ax.YGrid = 'off';
xlabel(ax, T.fig_mass_axis);
words = {T.fig_arch_shown, T.fig_arch_ranked, sprintf(T.fig_arch_band, band)};
legend(ax, h(isgraphics(h)), words(isgraphics(h)), 'Location', 'eastoutside', 'Box', 'off', ...
    'FontSize', 10.5);
title(ax, T.fig_arch_title, 'FontWeight', 'normal', 'FontSize', 13);
subtitle(ax, notes, 'FontSize', 10, 'Color', [0.35 0.38 0.44], 'Interpreter', 'none');
hold(ax, 'off');
gbd.io.writeAtomic(file, @(tmp) exportgraphics(fig, tmp, 'Resolution', 150));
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

function parts = massRows(e, T, code, plain)
% The parts of the mass entry e ([] when there is none): its outputs m_* in kg but the
% total and the shares of a part (gbd.arch.entries.massShares: m_shaft,prop of
% m_shafts), in trace order, with their label: the row of the name in the architecture
% code when the dictionary has one (part_M3_m_gear_4 for m_gear,4 of M3: its output
% gear), else, with plain planet bearings (plain), part_m_planets_plain for the planets and
% else that of the name before a stage tag ("Güneş dişlisi" for m_sun and
% m_sun,2), which the figure writes with the name after it ("Güneş dişlisi (m_sun,2)");
% the housing, accessory drives and misc parts are the rough estimates.
parts = struct('name', {}, 'label', {}, 'mass', {}, 'rough', {});
if isempty(e)
    return
end
for k = 1:height(e.outputs)
    name = e.outputs.name{k};
    if startsWith(name, 'm_') && ~any(strcmp(name, [{'m_total'}, gbd.arch.entries.massShares()])) ...
            && strcmp(e.outputs.unit{k}, 'kg')
        label = name;
        own = ['part_' code '_' strrep(name, ',', '_')];  % a row of the architecture: M3, m_gear,4
        base = ['part_' strtok(name, ',')];          % a part of a tagged stage: m_sun,2
        if isfield(T, own)
            label = T.(own);
        elseif strcmp(base, 'part_m_planets') && plain
            label = T.part_m_planets_plain;
        elseif isfield(T, base)
            label = T.(base);
        end
        parts(end + 1) = struct('name', name, 'label', label, 'mass', e.outputs.value{k}, ...
            'rough', any(strcmp(name, {'m_housing', 'm_accessory', 'm_misc'}))); %#ok<AGROW>
    end
end
end

function rows = safetyRows(res, lang, T)
% The '>=' checks of the stage, shaft and bearing entries whose quantity is
% dimensionless (unitOf gives '–'), in trace order, each with the heading of its group:
% a stage the beginning of its entry's title in lang (up to its colon), as the trace
% names the stage, the shafts and bearings their dictionary rows (group_*).
rows = struct('group', {}, 'heading', {}, 'quantity', {}, 'value', {}, 'limit', {}, 'pass', {});
for id = {'stage1', 'stage2', 'layout.shafts', 'layout.bearings'}
    e = traceEntry(res, id{1});
    if isempty(e)
        continue
    end
    heading = T.(['group_' strrep(id{1}, '.', '_')]);
    title = e.(['title_' lang]);
    if startsWith(id{1}, 'stage') && contains(title, ':')
        heading = extractBefore(title, ':');
    end
    for c = reshape(e.checks, 1, [])
        if strcmp(c.op, '>=') && isfinite(c.limit) && strcmp(unitOf(e, c.quantity), '–')
            rows(end + 1) = struct('group', id{1}, 'heading', heading, 'quantity', c.quantity, ...
                'value', c.value, 'limit', c.limit, 'pass', c.pass); %#ok<AGROW>
        end
    end
end
end

function rows = rankedRows(res, lang)
% The ranked candidates of an automatic run in the order of the ranking: code, short
% name (its description's), mass of the selected design in kg and near (within the
% band of the selection); none for a forced run or without a ranked candidate.
rows = struct('code', {}, 'short', {}, 'mass', {}, 'near', {});
if ~strcmp(res.mode, 'auto') || isempty(res.candidates)
    return
end
C = res.candidates([res.candidates.rank] >= 1);      % NaN: not ranked
[~, order] = sort([C.rank]);
for c = reshape(C(order), 1, [])
    a = gbd.arch.byCode(res.catalog, c.code);
    d = a.describe(c.R.best, lang);
    rows(end + 1) = struct('code', c.code, 'short', d.short, 'mass', c.mass, 'near', c.near); %#ok<AGROW>
end
end

% ---------------------------------------------------------------- helpers

function lines = wrapped(s, n, indent)
% The text s in lines of at most n characters where its words allow, broken between
% words, the lines after the first starting with indent.
words = strsplit(strtrim(s), ' ');
lines = words(1);
for k = 2:numel(words)
    if numel(lines{end}) + 1 + numel(words{k}) > n
        lines{end + 1} = [indent words{k}]; %#ok<AGROW>
    else
        lines{end} = [lines{end} ' ' words{k}];
    end
end
end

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

function s = designNote(ok, T)
% Which design the figure shows.
if ok
    s = T.fig_selected;
else
    s = T.fig_trace_design;
end
end
