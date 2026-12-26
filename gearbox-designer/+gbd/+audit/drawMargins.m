function name = drawMargins(ax, rows, lang)
%DRAWMARGINS How far the conditions closest to their limits are from them.
%   name = gbd.audit.drawMargins(ax, rows, lang) draws the rows of gbd.audit.run with the smallest
%   margins, at most twelve, in the axes ax: a bar per condition, its margin in percent of the
%   limit, the one closest to its limit at the top; what is not met lies left of zero, in red.
%   The numbers stand beside the bars. It gives the title of the drawing.

r = rows(ismember({rows.state}, {'pass', 'cured', 'fail'}) & isfinite([rows.margin]));
[~, order] = sort([r.margin]);
r = r(order(1:min(end, 12)));
m = max(min(100 * [r.margin], 150), -100);
cla(ax);
hold(ax, 'on');
colors = struct('fail', [0.706 0.137 0.094], 'pass', [0.106 0.361 0.659], 'cured', [0.106 0.361 0.659]);
ink = [0.114 0.153 0.200];
for j = 1:numel(r)
    barh(ax, j, m(j), 0.55, 'FaceColor', colors.(r(j).state), 'EdgeColor', 'none');
    side = 'left';
    gap = 2;
    if m(j) < 0
        [side, gap] = deal('right', -2);
    end
    text(ax, m(j) + gap, j, gbd.ui.amountText(100 * r(j).margin, '%', lang, 2), 'HorizontalAlignment', side, 'FontSize', 9, 'Color', ink, ...
        'Interpreter', 'none');
end
plot(ax, [0 0], [0.4, numel(r) + 0.6], '-', 'Color', ink, 'LineWidth', 1);
hold(ax, 'off');
labels = arrayfun(@(x) gbd.ui.prose(x.(['name_' lang]), 'plain'), r, 'UniformOutput', false);
set(ax, 'YDir', 'reverse', 'YTick', 1:numel(r), 'YTickLabel', labels, 'TickLabelInterpreter', 'none', 'FontSize', 9, 'Box', 'off', ...
    'XGrid', 'on', 'GridColor', [0.85 0.87 0.90], 'GridAlpha', 1, 'XColor', [0.357 0.400 0.459], 'YColor', ink, 'TickLength', [0 0]);
span = max(max(m) - min(min(m), 0), 10);
xlim(ax, [min(min(m), 0) - 0.14 * span, max(max(m), 0) + 0.14 * span]);
ylim(ax, [0.4, numel(r) + 0.6]);
xlabel(ax, sprintf(gbd.ui.str('auditpage_doc_margin', lang)), 'Interpreter', 'none');
name = gbd.ui.str('auditpage_doc_chart', lang);
end
