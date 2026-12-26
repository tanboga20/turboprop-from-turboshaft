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
%                         its description (tooth counts and modules in words, a stage a
%                         line) with the total mass; needs res.R.best
%     mass_breakdown.png  the parts of the trace entry 'mass', each with its share of
%                         the total
%     safety_factors.png  the safety factors of the trace entries stage1, stage2,
%                         layout.shafts and layout.bearings (an entry the architecture
%                         does not write, such as stage2 of a one-stage architecture,
%                         is left out), each against its minimum: their '>=' checks
%                         whose quantity is dimensionless ('–' by the unit rule the
%                         HTML report labels the checks with, unitOf); each stage under
%                         its name in words with the symbol after it, and under
%                         the heading its trace entry's title begins with (the text
%                         before its colon, in lang: 'Planet kademesi' for the one stage
%                         of M4), the shafts and bearings under their dictionary rows
%     architectures.png   only in an automatic run with a ranked candidate: the total
%                         mass of the selected design of each ranked candidate as a
%                         bar, in the order of the ranking, the shown one marked, and
%                         under the title the candidates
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
%   shown.mass_breakdown (name, label, mass in kg), shown.safety_factors
%   (group, heading, quantity, label, value, limit, pass) and shown.architectures (code, short name,
%   mass in kg; the ranked candidates in their order), each empty
%   when its figure is not written. Numbers are written in the format of lang (gbd.ui.fmt),
%   at the axes too, and carry their unit;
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
        fullfile(folder, names{2}), T, lang);
end
if drawn(3)
    files{end + 1} = safetyFactors(shown.safety_factors, res.ok, fullfile(folder, names{3}), T, lang);
end
if drawn(4)
    files{end + 1} = architectures(shown.architectures, res, fullfile(folder, names{4}), T, lang);
end
end

% ---------------------------------------------------------------- figures

function file = gearbox3d(res, file, T, lang)
% The selected design drawn by its architecture, its description in the title.
L = res.R.best;
a = gbd.arch.byCode(res.catalog, res.arch);
d = a.describe(L, lang);
[fig, cleanup] = newFigure([1280 860]); %#ok<ASGLU> closes the figure
lay = tiledlayout(fig, 1, 1, 'Padding', 'tight');
ax = nexttile(lay);
p = a.draw(ax, L);
camzoom(ax, 1.25);
stages = strsplit(d.line, ' · ');
stages{end} = sprintf(T.fig_view_line, stages{end}, gbd.ui.fmt(gbd.arch.massOf(L), lang, 'Decimals', 2));
title(lay, [{sprintf(T.fig_view_title, d.name)}, stages], 'FontSize', 12);
legend(ax, p.h, gbd.viz.partTexts(p, lang), 'Location', 'northeast', 'FontSize', 11, 'Box', 'off');
gray = [0.35 0.38 0.44];
text(ax, p.input(1), p.input(2), p.input(3), T.fig_from_turbine, 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'bottom', 'FontSize', 11, 'Color', gray);
text(ax, p.output(1), p.output(2), p.output(3), T.fig_to_propeller, 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'top', 'FontSize', 11, 'Color', gray);
gbd.io.writeAtomic(file, @(tmp) exportgraphics(fig, tmp, 'Resolution', 150));
end

function file = massBreakdown(parts, e, ok, file, T, lang)
m = [parts.mass];
total = e.outputs.value{strcmp(e.outputs.name, 'm_total')};
n = numel(m);
num = @(x, decimals) gbd.ui.fmt(x, lang, 'Decimals', decimals);

[fig, cleanup] = newFigure([1180 700]); %#ok<ASGLU> closes the figure
ax = axes(fig, 'Position', [0.36 0.10 0.58 0.74]);
hold(ax, 'on');
y = 1:n;
bars(ax, y, m, [0.27 0.50 0.75]);
for k = 1:n
    text(ax, m(k) + 0.01 * max(m), y(k), sprintf('%s kg (%s %%)', num(m(k), 2), num(100 * m(k) / total, 1)), ...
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
title(ax, sprintf(T.fig_mass_title, num(total, 2)), 'FontWeight', 'normal', 'FontSize', 13);
subtitle(ax, [{designNote(ok, T)}, regexp(T.fig_mass_note, '(?<=\.) ', 'split')], 'FontSize', 10.5, 'Color', [0.35 0.38 0.44]);
hold(ax, 'off');
writePicture(fig, file, lang);
end

function file = safetyFactors(rows, ok, file, T, lang)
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
ax = axes(fig, 'Position', [0.42 0.08 0.55 0.82]);          % at the left the words of the checks
hold(ax, 'on');
h = [bars(ax, y(pass), [rows(pass).value], [0.18 0.60 0.40]), ...
     bars(ax, y(~pass), [rows(~pass).value], [0.80 0.22 0.18]), gobjects(1)];
for k = 1:n
    h(3) = plot(ax, [rows(k).limit, rows(k).limit], y(k) + [-0.42, 0.42], 'k-', 'LineWidth', 2);
    text(ax, rows(k).value + 0.01 * xmax, y(k), gbd.ui.fmt(rows(k).value, lang, 'Decimals', 2), ...
        'VerticalAlignment', 'middle', 'FontSize', 10);
end
for g = 1:numel(groups)
    text(ax, 0, heads(g), rows(find(strcmp({rows.group}, groups{g}), 1)).heading, 'FontWeight', 'bold', ...
        'FontSize', 11, 'VerticalAlignment', 'middle', 'HorizontalAlignment', 'left');
end
names = arrayfun(@(r) strtrim(sprintf('%s (%s)', r.label, gbd.ui.prose(r.quantity, 'plain'))), rows, 'UniformOutput', false);
set(ax, 'YDir', 'reverse', 'YTick', y, 'YTickLabel', names, 'TickLabelInterpreter', 'none', ...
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
writePicture(fig, file, lang);
end

function file = architectures(rows, res, file, T, lang)
% One bar per ranked candidate in the order of the ranking, the shown one first; the candidates screened out or failed, with
% their reasons as the run wrote them, under the title.
n = numel(rows);
m = [rows.mass];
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
h = [bars(ax, y(1), m(1), [0.18 0.60 0.40]), bars(ax, y(2:end), m(2:end), [0.27 0.50 0.75])];
for k = 1:n
    text(ax, m(k) + 0.01 * max(m), y(k), [gbd.ui.fmt(m(k), lang, 'Decimals', 2) ' kg'], 'VerticalAlignment', 'middle', ...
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
words = {T.fig_arch_shown, T.fig_arch_ranked};
legend(ax, h(isgraphics(h)), words(isgraphics(h)), 'Location', 'eastoutside', 'Box', 'off', ...
    'FontSize', 10.5);
title(ax, T.fig_arch_title, 'FontWeight', 'normal', 'FontSize', 13);
subtitle(ax, notes, 'FontSize', 10, 'Color', [0.35 0.38 0.44], 'Interpreter', 'none');
hold(ax, 'off');
writePicture(fig, file, lang);
end

function writePicture(fig, file, lang)
% The figure as a picture, with a decimal comma at its axes in Turkish.
if strcmp(lang, 'tr')
    gbd.report.doc.commaTicks(fig);
end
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
% m_sun,2), which the figure writes with the name after it ("Güneş dişlisi (m_sun,2)").
parts = struct('name', {}, 'label', {}, 'mass', {});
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
        parts(end + 1) = struct('name', name, 'label', label, 'mass', e.outputs.value{k}); %#ok<AGROW>
    end
end
end

function rows = safetyRows(res, lang, T)
% The '>=' checks of the stage, shaft and bearing entries whose quantity is
% dimensionless (unitOf gives '–'), in trace order, each with the heading of its group:
% a stage the beginning of its entry's title in lang (up to its colon), as the trace
% names the stage, the shafts and bearings their dictionary rows (group_*).
rows = struct('group', {}, 'heading', {}, 'quantity', {}, 'label', {}, 'value', {}, 'limit', {}, 'pass', {});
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
                'label', safetyLabel(c.quantity, T), 'value', c.value, 'limit', c.limit, 'pass', c.pass); %#ok<AGROW>
        end
    end
end
end

function s = safetyLabel(name, T)
% A safety factor of the trace in words, as nobody explains the symbols beside a drawing: which
% failure, of which part and at which load ('S_F,1,sp,st': 'tooth root, sun–planet, smaller gear,
% short-time torque'), from the rows fig_sf_*. The symbol alone when it is none of them.
s = '';
kind = regexp(name, '^(S_H|S_F|n_f|n_y|n_u|s_0)(?=[,_]|$)', 'match', 'once');
if isempty(kind)
    return
end
rest = regexp(name(numel(kind) + 1:end), '[^,_]+', 'match');
number = rest(cellfun(@(c) isscalar(c) && any(c == '0':'9'), rest));   % of the gear, or of the stage
of = rest(ismember(rest, {'sp', 'pr', 'in', 'mid', 'prop'}));
load = rest(ismember(rest, {'st', 'lo'}));
if numel(rest) > numel(number) + numel(of) + numel(load)
    return
end
if strcmp(kind, 'S_F') && ~isempty(number)
    of = [of, {'pair'}];
    of = {sprintf('%s_%d', of{1}, 2 - mod(str2double(number{1}), 2))};     % gears 3 and 4: the pair of stage 2
end
words = {T.(['fig_sf_' kind])};
if ~isempty(of)
    words{end + 1} = T.(['fig_sf_' of{1}]);
end
if strcmp(kind, 's_0') && ~isempty(number)
    words{end + 1} = sprintf(T.fig_sf_stage, number{1});
end
if ~isempty(load)
    words{end + 1} = T.(['fig_sf_' load{1}]);
end
s = strjoin(words, ', ');
end

function rows = rankedRows(res, lang)
% The ranked candidates of an automatic run in the order of the ranking: code, short
% name (its description's) and mass of the selected design in kg; none for a forced run
% or without a ranked candidate.
rows = struct('code', {}, 'short', {}, 'mass', {});
if ~strcmp(res.mode, 'auto') || isempty(res.candidates)
    return
end
C = res.candidates([res.candidates.rank] >= 1);      % NaN: not ranked
[~, order] = sort([C.rank]);
for c = reshape(C(order), 1, [])
    a = gbd.arch.byCode(res.catalog, c.code);
    d = a.describe(c.R.best, lang);
    rows(end + 1) = struct('code', c.code, 'short', d.short, 'mass', c.mass); %#ok<AGROW>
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
