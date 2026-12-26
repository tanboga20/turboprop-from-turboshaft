function title = drawStack(ax, lang, C, lo, hi, result)
%DRAWSTACK The spread of a tolerance chain.
%   title = drawStack(ax, lang, C, lo, hi, result) draws into the axes ax the histogram of
%   the Monte Carlo samples of C (gbd.calc.stack.chain) [% of the samples per bar], the
%   worst-case and the RSS limits and the range asked for (lo, hi; hi may be empty) [mm];
%   result, {tr, en}, names the horizontal axis. Returns its title in lang 'tr' or 'en'.

hold(ax, 'on');
h = gobjects(1, 0);
names = {};
if ~isempty(C.mc.counts)
    centre = (C.mc.edges(1:end - 1) + C.mc.edges(2:end)) / 2;
    h(end + 1) = bar(ax, centre, 100 * C.mc.counts / sum(C.mc.counts), 1, 'FaceColor', [0.72 0.80 0.90], ...
        'EdgeColor', 'none');
    names{end + 1} = gbd.ui.str('stack_fig_mc', lang);
end
h = [h, limits(ax, C.wc, '-', [0.75 0.10 0.10]), limits(ax, C.rss, '--', [0.10 0.30 0.65]), ...
    limits(ax, [lo, hi], ':', [0 0 0])];
names = [names, {gbd.ui.str('stack_fig_wc', lang), gbd.ui.str('stack_fig_rss', lang), ...
    gbd.ui.str('stack_fig_range', lang)}];
hold(ax, 'off');
x = [C.wc, C.rss, lo, hi];
margin = max(0.05 * (max(x) - min(x)), 1e-4);
xlim(ax, [min(x) - margin, max(x) + margin]);
xlabel(ax, [result{1 + strcmp(lang, 'en')} ' [mm]']);
ylabel(ax, gbd.ui.str('stack_fig_count', lang));
legend(ax, h, names, 'Location', 'northoutside', 'NumColumns', 2);
title = gbd.ui.str('stack_fig_title', lang);
end

function h = limits(ax, x, style, color)
% A vertical line at each value of x; the handle of the first.
for k = 1:numel(x)
    line = xline(ax, x(k), style, 'LineWidth', 1.6, 'Color', color);
    if k == 1
        h = line;
    end
end
end
