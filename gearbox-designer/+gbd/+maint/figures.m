function F = figures(M)
%FIGURES The drawings of the maintenance plan.
%   F = gbd.maint.figures(M), M of gbd.maint.plan, is a struct array with id, draw, a function
%   title = draw(ax, lang), and note_tr, note_en, a sentence that says how to read it:
%     section   the gearbox cut open, a number at every part (gbd.maint.section)
%     chance    the chance to run without a fatigued bearing over the hours, of one bearing
%               and of the whole box, with the period chosen
%     period    the period over the percentages the user can choose from
%     share     what part of the early failures is expected from each bearing
%     lines     the vibration frequencies on one axis
%   A drawing without data is left out: the three in the middle need a known life.

F = struct('id', {}, 'draw', {}, 'note_tr', {}, 'note_en', {});
if ~M.ok
    return
end
known = M.life.n > 0;
S = {'section', @(ax, lang) gbd.maint.section(ax, lang, M.P), true
    'chance', @(ax, lang) chance(ax, lang, M), known
    'period', @(ax, lang) period(ax, lang, M), known
    'share', @(ax, lang) share(ax, lang, M), known
    'lines', @(ax, lang) lines(ax, lang, M), true};
for k = 1:size(S, 1)
    if S{k, 3}
        t = gbd.calc.shared.say(['maintdoc_fig_' S{k, 1} '_note']);
        if strcmp(S{k, 1}, 'section') && any(strcmp({M.P.parts.kind}, 'shaft') & arrayfun(@isBeside, M.P.parts))
            t = strcat(t, {' '}, gbd.calc.shared.say('maintdoc_fig_section_side'));
        end
        F(end + 1) = struct('id', S{k, 1}, 'draw', S{k, 2}, 'note_tr', t{1}, 'note_en', t{2}); %#ok<AGROW>
    end
end
end

function tf = isBeside(p)
% Whether a part has its axis beside the plane of the section.
t = vertcat(p.instances.t);
tf = any(abs(t(:, 1)) > 1);
end

function c = colors()
c = struct('box', [0.106 0.361 0.659], 'one', [0.60 0.64 0.70], 'mark', [0.706 0.137 0.094], 'ink', [0.114 0.153 0.200], ...
    'soft', [0.357 0.400 0.459]);
end

function name = chance(ax, lang, M)
% One bearing falls slowly, the box with all its bearings fast; both at the chosen percentage.
c = colors();
T = gbd.ui.str(lang);
one = gbd.maint.life('set', M.why.weakest.L10_h, M.why.weakest.kind);
last = 1.15 * M.why.one_h;
t = linspace(0, last, 300);
hold(ax, 'on');
plot(ax, t, 100 * gbd.maint.life('reliability', one, t), '-', 'Color', c.one, 'LineWidth', 2.5);
plot(ax, t, 100 * gbd.maint.life('reliability', M.life, t), '-', 'Color', c.box, 'LineWidth', 2.5);
pct = min(max(M.pct, M.rel.lo), M.rel.hi);
plot(ax, [0 last], [pct pct], '--', 'Color', c.soft, 'LineWidth', 1);
ylim(ax, [max(0, floor(100 * gbd.maint.life('reliability', M.life, last) / 10) * 10), 100]);
low = ylim(ax);
hours = @(x) gbd.ui.fmt(10 * floor(x / 10), lang);
high = low(1) + [0.20 0.42] * diff(low);    % the second label stands between the two curves
for x = [M.why.period_h, M.why.one_h]
    y = high(1 + (x == M.why.one_h));
    plot(ax, [x x], [low(1) pct], ':', 'Color', c.mark, 'LineWidth', 1.4);
    plot(ax, x, pct, 'o', 'MarkerFaceColor', c.mark, 'MarkerEdgeColor', 'w', 'MarkerSize', 8);
    text(ax, x + 0.012 * last, y, sprintf(T.maintdoc_fig_hours, hours(x)), 'Color', c.mark, ...
        'FontSize', 11, 'FontWeight', 'bold');
end
text(ax, 0.60 * last, pct - 0.035 * diff(low), sprintf(T.maintdoc_fig_chosen, gbd.ui.fmt(pct, lang)), 'Color', c.soft, ...
    'HorizontalAlignment', 'center', 'FontSize', 10.5);
% each curve has its name beside it; a legend would have to be looked up
x = 0.34 * last;
text(ax, x, 100 * gbd.maint.life('reliability', one, x) + 0.045 * diff(low), T.maintdoc_fig_one, 'Color', c.soft, ...
    'FontSize', 11, 'FontWeight', 'bold');
text(ax, x + 0.015 * last, 100 * gbd.maint.life('reliability', M.life, x) + 0.02 * diff(low), ...
    sprintf(T.maintdoc_fig_box, gbd.ui.fmt(M.life.n, lang)), 'Color', c.box, 'FontSize', 11, 'FontWeight', 'bold');
ylim(ax, [low(1), 100 + 0.05 * diff(low)]);
set(ax, 'YTick', low(1):10:100);
framed(ax, lang, T.maintdoc_fig_hours_axis, T.maintdoc_fig_chance_axis);
name = T.maintdoc_fig_chance;
end

function name = period(ax, lang, M)
% A bar for every whole percentage; the chosen one marked.
c = colors();
T = gbd.ui.str(lang);
C = M.rel.curve;
hold(ax, 'on');
h = bar(ax, C.pct, C.period_h, 0.72, 'FaceColor', 'flat', 'EdgeColor', 'none');
h.CData = repmat(c.one, height(C), 1);
k = find(C.pct == round(M.pct), 1);
if ~isempty(k)
    h.CData(k, :) = c.box;
end
for i = 1:height(C)
    text(ax, C.pct(i), C.period_h(i) + 0.02 * max(C.period_h), gbd.ui.fmt(10 * floor(C.period_h(i) / 10), lang), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', 10.5, 'Color', c.ink);
end
ylim(ax, [0 1.12 * max(C.period_h)]);
set(ax, 'XTick', C.pct);
framed(ax, lang, T.maintdoc_fig_pct_axis, T.maintdoc_fig_period_axis);
name = T.maintdoc_fig_period;
end

function name = share(ax, lang, M)
% A bar per bearing part, the largest on top.
c = colors();
T = gbd.ui.str(lang);
I = M.life.items([M.life.items.share] > 0);
[~, k] = sort([I.share]);
I = I(k);
x = 100 * [I.share];
barh(ax, 1:numel(x), x, 0.7, 'FaceColor', c.box, 'EdgeColor', 'none');
hold(ax, 'on');
for i = 1:numel(x)
    text(ax, x(i) + 0.01 * max(x), i, sprintf(T.maintdoc_fig_pct, gbd.ui.fmt(round(x(i)), lang)), 'FontSize', 11, 'Color', c.ink);
end
names = arrayfun(@(q) sprintf('%s (%d)', q.(['label_' lang]), q.count), I, 'UniformOutput', false);
set(ax, 'YTick', 1:numel(x), 'YTickLabel', names, 'YLim', [0.4 numel(x) + 0.6], 'XLim', [0 1.14 * max(x)], 'TickLabelInterpreter', 'none');
framed(ax, lang, T.maintdoc_fig_share_axis, '');
ax.YGrid = 'off';
name = T.maintdoc_fig_share;
end

function name = lines(ax, lang, M)
% Every known line on a logarithmic axis, its name beside it.
c = colors();
T = gbd.ui.str(lang);
F = M.monitoring(isfinite([M.monitoring.hz]) & [M.monitoring.hz] > 0);
[~, k] = sort([F.hz]);
F = F(k);
hold(ax, 'on');
hue = struct('shaft', c.one, 'mesh', c.box, 'planet_pass', [0.16 0.55 0.42], 'planet', [0.16 0.55 0.42], ...
    'planet_bearing', [0.80 0.47 0.13]);
names = gobjects(1, 0);
for i = 1:numel(F)
    f = F(i);
    plot(ax, [f.hz f.hz], [0 i], '-', 'Color', hue.(f.kind), 'LineWidth', 2);
    plot(ax, f.hz, i, 'o', 'MarkerFaceColor', hue.(f.kind), 'MarkerEdgeColor', 'w', 'MarkerSize', 7);
    words = sprintf('%s: %s Hz', regexprep(f.(['label_' lang]), '\s*\(.*$', ''), gbd.ui.fmt(f.hz, lang, 'Significant', 4));
    side = 'left';
    x = f.hz * 1.08;
    if i > numel(F) / 2
        side = 'right';
        x = f.hz / 1.08;
    end
    names(i) = text(ax, x, i, words, 'FontSize', 10, 'Color', c.ink, 'HorizontalAlignment', side, 'BackgroundColor', 'w', ...
        'Margin', 1); %#ok<AGROW>
end
uistack(names, 'top');                      % no line runs through a name
set(ax, 'XScale', 'log', 'YTick', [], 'YLim', [0 numel(F) + 0.8], 'XLim', [F(1).hz / 3, F(end).hz * 2]);
framed(ax, lang, T.maintdoc_fig_hz_axis, '');
name = T.maintdoc_fig_lines;
end

function framed(ax, lang, x, y)
% The look all of them share, the numbers of the axes in the format of the language.
set(ax, 'Box', 'off', 'FontSize', 11, 'YGrid', 'on', 'GridAlpha', 0.15, 'TickDir', 'out', 'XColor', [0.36 0.40 0.46], ...
    'YColor', [0.36 0.40 0.46]);
xlabel(ax, x);
ylabel(ax, y);
for a = {'X', 'Y'}
    if strcmp(ax.([a{1} 'TickLabelMode']), 'auto')
        v = ax.([a{1} 'Tick']);
        if ~isempty(v)
            ax.([a{1} 'Tick']) = v;         % a new size of the axes must not move them under their labels
            ax.([a{1} 'TickLabel']) = arrayfun(@(q) gbd.ui.fmt(q, lang), v, 'UniformOutput', false);
        end
    end
end
end
