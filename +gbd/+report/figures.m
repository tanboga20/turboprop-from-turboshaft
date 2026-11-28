function files = figures(res, folder, lang)
%FIGURES Figures of a gbd.run result, as PNG files.
%   files = gbd.report.figures(res, folder)
%   files = gbd.report.figures(res, folder, lang)    lang 'tr' (default) or 'en'
%
%   Writes into folder (made when missing) each figure the result has the data for:
%     gearbox_3d.png      the selected design in 3-D (gbd.viz.drawM1) with its tooth
%                         counts, modules, centre distance and mass; needs res.R.best
%     mass_breakdown.png  the parts of the trace entry 'mass' against the mass limit
%                         m_max, rough estimates marked, each with its share
%     safety_factors.png  the safety factors (dimensionless '>=' checks) of the trace
%                         entries stage1, stage2, layout.shafts and layout.bearings,
%                         each against its minimum
%   The mass and safety figures read the calculation trace, so their numbers are those
%   of the HTML report. A failed run gets what its trace allows: the run stopped by the
%   mass limit has the mass and safety figures of the lightest design but no 3-D view,
%   a run stopped before M1 has none. Missing data is never an error. files lists the
%   files written (cell row of paths). Every number carries its unit; the fixed texts
%   are in texts() below (they move to data/strings.csv with the interface dictionary).

if nargin < 3
    lang = 'tr';
end
lang = checkLang(lang);
T = texts(lang);
if ~isfolder(folder)
    mkdir(folder);
end
files = cell(1, 0);
if ~isempty(res.R) && isfield(res.R, 'best') && ~isempty(res.R.best)
    files{end + 1} = gearbox3d(res.R.best, fullfile(folder, 'gearbox_3d.png'), T);
end
e = traceEntry(res, 'mass');
if ~isempty(e)
    files{end + 1} = massBreakdown(e, res.ok, fullfile(folder, 'mass_breakdown.png'), T);
end
rows = safetyRows(res);
if ~isempty(rows)
    files{end + 1} = safetyFactors(rows, res.ok, fullfile(folder, 'safety_factors.png'), T);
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
title(lay, {T.view_title, sprintf(T.view_line, t.z1, t.z2, numText(L.s1.mn), L.s1.g.a, ...
    t.zs, t.zp, t.zr, t.N, numText(L.s2.m), L.mass.total)}, 'FontSize', 12);
legend(ax, [p.pinion, p.gear, p.sun, p.planet, p.ring, p.carrier, p.shaft], ...
    {T.pinion, T.gear, T.sun, sprintf(T.planets, t.N), T.ring, T.carrier, T.shafts}, ...
    'Location', 'northeast', 'FontSize', 11, 'Box', 'off');
text(ax, p.input(1) - 25, p.input(2), p.input(3), T.from_turbine, 'HorizontalAlignment', 'right', ...
    'FontSize', 11, 'Color', [0.35 0.38 0.44]);
text(ax, p.output(1), p.output(2), p.output(3) - 15, T.to_propeller, 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'top', 'FontSize', 11, 'Color', [0.35 0.38 0.44]);
exportgraphics(fig, file, 'Resolution', 150);
end

function file = massBreakdown(e, ok, file, T)
names = e.outputs.name;
units = e.outputs.unit;
part = startsWith(names, 'm_') & ~strcmp(names, 'm_total') & strcmp(units, 'kg');
m = cell2mat(e.outputs.value(part)).';
names = names(part).';
total = e.outputs.value{strcmp(e.outputs.name, 'm_total')};
c = e.checks(strcmp({e.checks.quantity}, 'm_total'));
rough = ismember(names, {'m_housing', 'm_accessory', 'm_misc'});
n = numel(m);

[fig, cleanup] = newFigure([1180 700]); %#ok<ASGLU> closes the figure
ax = axes(fig, 'Position', [0.36 0.10 0.58 0.76]);
hold(ax, 'on');
y = 1:n;
h = [bars(ax, y(~rough), m(~rough), [0.27 0.50 0.75]), bars(ax, y(rough), m(rough), [0.85 0.65 0.25])];
words = {T.from_dimensions, T.rough_estimate};
for k = 1:n
    text(ax, m(k) + 0.01 * max(m), y(k), sprintf('%.2f kg (%.1f %%)', m(k), 100 * m(k) / total), ...
        'VerticalAlignment', 'middle', 'FontSize', 10.5);
end
labels = cellfun(@(nm) sprintf('%s (%s)', partLabel(nm, T), nm), names, 'UniformOutput', false);
set(ax, 'YDir', 'reverse', 'YTick', y, 'YTickLabel', labels, 'TickLabelInterpreter', 'none', ...
    'FontSize', 11, 'Box', 'off');
ylim(ax, [0.4, n + 0.6]);
xlim(ax, [0, 1.32 * max(m)]);
grid(ax, 'on');
ax.YGrid = 'off';
xlabel(ax, T.mass_axis);
verdict = T.mass_over;
if ~isempty(c) && all([c.pass])
    verdict = T.mass_kept;
end
limitText = '';
if ~isempty(c)
    limitText = sprintf(T.mass_limit, c(1).limit, verdict);
end
title(ax, sprintf(T.mass_title, total, limitText), 'FontWeight', 'normal', 'FontSize', 13);
subtitle(ax, {designNote(ok, T), T.mass_note}, 'FontSize', 10.5, 'Color', [0.35 0.38 0.44]);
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
    text(ax, 0, heads(g), groupLabel(groups{g}, T), 'FontWeight', 'bold', 'FontSize', 11, ...
        'VerticalAlignment', 'middle', 'HorizontalAlignment', 'left');
end
set(ax, 'YDir', 'reverse', 'YTick', y, 'YTickLabel', {rows.quantity}, 'TickLabelInterpreter', 'none', ...
    'FontSize', 10.5, 'Box', 'off');
xlim(ax, [0, xmax]);
ylim(ax, [0.6, at + 0.6]);
grid(ax, 'on');
ax.YGrid = 'off';
xlabel(ax, T.safety_axis);
words = {T.value_pass, T.value_fail, T.minimum};
legend(ax, h(isgraphics(h)), words(isgraphics(h)), 'Location', 'northeast', 'Box', 'off');
title(ax, T.safety_title, 'FontWeight', 'normal', 'FontSize', 13);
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

function rows = safetyRows(res)
% The dimensionless '>=' checks of the stage, shaft and bearing entries, in trace order.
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

function u = unitOf(e, quantity)
% Unit of a check quantity: that of the same name in the outputs or inputs of the
% entry, also with a trailing remark in parentheses removed; '–' if neither has it.
names = {quantity, strtrim(regexprep(quantity, '\s*\(.*\)$', ''))};
for n = names
    for t = {e.outputs, e.inputs}
        k = find(strcmp(t{1}.name, n{1}), 1);
        if ~isempty(k)
            u = t{1}.unit{k};
            return
        end
    end
end
u = '–';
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
    s = T.selected;
else
    s = T.trace_design;
end
end

function s = partLabel(name, T)
k = find(strcmp(T.parts(:, 1), name), 1);
if isempty(k)
    s = name;
else
    s = T.parts{k, 2};
end
end

function s = groupLabel(id, T)
k = find(strcmp(T.groups(:, 1), id), 1);
s = T.groups{k, 2};
end

function lang = checkLang(lang)
if ~((ischar(lang) && isrow(lang)) || (isstring(lang) && isscalar(lang))) ...
        || ~any(strcmp(char(lang), {'tr', 'en'}))
    error('gbd:report:lang', 'lang must be ''tr'' or ''en''.');
end
lang = char(lang);
end

function T = texts(lang)
% Fixed texts of the figures: id, Turkish, English.
c = {
    'view_title',      'M1: kaçık helisel birinci kademe + planet kademesi (seçilen tasarım)', ...
                       'M1: offset helical first stage + planetary stage (selected design)'
    'view_line',       'z_1/z_2 = %d/%d, m_n = %s mm, a_1 = %.2f mm   |   z_s/z_p/z_r = %d/%d/%d, N = %d, m = %s mm   |   toplam kütle %.2f kg', ...
                       'z_1/z_2 = %d/%d, m_n = %s mm, a_1 = %.2f mm   |   z_s/z_p/z_r = %d/%d/%d, N = %d, m = %s mm   |   total mass %.2f kg'
    'pinion',          'pinyon (kaçık, helisel)',              'pinion (offset, helical)'
    'gear',            'birinci kademe çarkı (helisel)',       'first-stage gear (helical)'
    'sun',             'güneş dişlisi',                        'sun gear'
    'planets',         'planetler (%d)',                       'planets (%d)'
    'ring',            'çember dişli (saydam)',                'ring gear (transparent)'
    'carrier',         'taşıyıcı ve planet pimleri (saydam)',  'carrier and planet pins (transparent)'
    'shafts',          'miller ve pervane flanşı',             'shafts and propeller flange'
    'from_turbine',    'güç türbininden',                      'from the power turbine'
    'to_propeller',    'pervaneye',                            'to the propeller'
    'mass_title',      'Kütle dökümü: toplam %.2f kg%s',       'Mass breakdown: total %.2f kg%s'
    'mass_limit',      ', sınır m_{max} = %.2f kg (%s)',       ', limit m_{max} = %.2f kg (%s)'
    'mass_note',       'Kaba model: parça kütleleri ana ölçülerden; gövde, aksesuar tahrikleri ve diğer parçalar kaba tahmindir.', ...
                       'Rough model: part masses from the main dimensions; the housing, accessory drives and misc parts are rough estimates.'
    'mass_axis',       'Kütle [kg]',                           'Mass [kg]'
    'from_dimensions', 'ana ölçülerden',                       'from the main dimensions'
    'rough_estimate',  'kaba tahmin',                          'rough estimate'
    'mass_kept',       'geçti',                                'met'
    'mass_over',       'aşıldı',                               'exceeded'
    'safety_title',    'Emniyet katsayıları ve en düşük değerleri', 'Safety factors and their minimums'
    'safety_axis',     'Emniyet katsayısı [–]',                'Safety factor [–]'
    'value_pass',      'değer (geçti)',                        'value (pass)'
    'value_fail',      'değer (kaldı)',                        'value (fail)'
    'minimum',         'en düşük değer (sınır)',               'minimum (limit)'
    'selected',        'Seçilen tasarım.',                     'Selected design.'
    'trace_design',    'Hesap tamamlanmadı; değerler hesap izindeki tasarımındır.', ...
                       'The run did not complete; the values are those of the design in the trace.'
    };
col = 2 + strcmp(lang, 'en');
T = cell2struct(c(:, col), c(:, 1), 1);
if strcmp(lang, 'en')
    T.parts = {
        'm_pinion', 'Pinion'; 'm_gear', 'First-stage gear'; 'm_sun', 'Sun gear'
        'm_planets', 'Planets with their rollers'; 'm_ring', 'Ring gear'; 'm_carrier', 'Carrier'
        'm_shafts', 'Shafts and propeller flange'; 'm_bearings', 'Main bearings'
        'm_housing', 'Housing (cast aluminium)'; 'm_accessory', 'Accessory drives'
        'm_misc', 'Misc (seals, jets, tubes, bolts, sensors)'};
    T.groups = {'stage1', 'First stage (offset helical)'; 'stage2', 'Planetary stage'
        'layout.shafts', 'Shafts'; 'layout.bearings', 'Planet bearing'};
else
    T.parts = {
        'm_pinion', 'Pinyon'; 'm_gear', 'Birinci kademe çarkı'; 'm_sun', 'Güneş dişlisi'
        'm_planets', 'Planetler (makaralarıyla)'; 'm_ring', 'Çember dişli'; 'm_carrier', 'Taşıyıcı'
        'm_shafts', 'Miller ve pervane flanşı'; 'm_bearings', 'Ana rulmanlar'
        'm_housing', 'Gövde (döküm alüminyum)'; 'm_accessory', 'Aksesuar tahrikleri'
        'm_misc', 'Diğer (sızdırmazlık, jet, boru, cıvata, sensör)'};
    T.groups = {'stage1', 'Birinci kademe (kaçık helisel)'; 'stage2', 'Planet kademesi'
        'layout.shafts', 'Miller'; 'layout.bearings', 'Planet rulmanı'};
end
end
