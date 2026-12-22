function title_ = tornado(ax, R, lang)
%TORNADO The drawing of a sensitivity result: the change of the mass, input by input.
%   title_ = gbd.sens.tornado(ax, R, lang) draws the result R of gbd.sens.run into the axes
%   ax and returns the title in lang ('tr' or 'en'). One band per input, the one with the
%   largest change of the mass at the top; in it one bar per value tried, the lowered value
%   above the raised one, each labelled at its end with the value and the change [%]. A
%   variant without a design has a word in place of its bar (no design, conflict, not run),
%   and one that leaves the design the same says so without a bar. Every bar and label carries its variant in its
%   Tag, '<id>.<side>' ('<id>.other<k>' for the k-th value of a choice).

t = @(id) gbd.ui.str(['sensitivity_' id], lang);
colors = struct('minus', [0.129 0.400 0.674], 'plus', [0.902 0.624 0], 'other', [0 0.620 0.451]);
RED = gbd.tools.Page.RED;
INK = gbd.tools.Page.INK;
V = gbd.sens.variables();
V = V(cellfun(@(id) find(strcmp({V.id}, id)), R.order));
d = [R.rows.dMass_pct];
reach = [min([0, d]), max([0, d])];             % NaN is ignored
if diff(reach) == 0
    reach = [-1 1];
end
width = diff(reach);
gap = 0.01 * width;

cla(ax);
hold(ax, 'on');
shown = struct();
for j = 1:numel(V)
    v = V(j);
    rows = R.rows(strcmp({R.rows.id}, v.id));
    n = numel(rows);
    for k = 1:n
        r = rows(k);
        y = j + (k - (n + 1) / 2) * 0.8 / max(n, 2);
        tag = [v.id '.' r.side];
        if strcmp(r.side, 'other')
            tag = sprintf('%s%d', tag, k);
        end
        value = gbd.sens.valueText(v, r.value, lang);
        [x, align, color] = deal(gap, 'left', INK);
        if strcmp(r.status, 'ok')
            if strcmp(r.changed, 'same')
                text_ = sprintf('%s: %s', value, t('word_same'));
            else
                text_ = sprintf('%s: %s', value, percent(r.dMass_pct, lang));
            end
            if r.dMass_pct ~= 0
                shown.(r.side) = barh(ax, y, r.dMass_pct, 0.68 / max(n, 2), 'FaceColor', colors.(r.side), ...
                    'EdgeColor', 'none', 'Tag', tag);
                x = r.dMass_pct + sign(r.dMass_pct) * gap;
                if r.dMass_pct < 0
                    align = 'right';
                end
            end
        else
            text_ = sprintf('%s: %s', value, t(['word_' r.status]));
            if ~strcmp(r.status, 'cancelled')
                color = RED;
            end
        end
        text(ax, x, y, text_, 'HorizontalAlignment', align, 'VerticalAlignment', 'middle', ...
            'FontSize', 10, 'Color', color, 'Interpreter', 'none', 'Tag', tag);
    end
end
xline(ax, 0, 'Color', INK);
hold(ax, 'off');
% room for the labels beside the bars: on the left only when a bar goes there
set(ax, 'YDir', 'reverse', 'YLim', [0.4, numel(V) + 0.6], 'YTick', 1:numel(V), ...
    'YTickLabel', {V.(['label_' lang])}, 'TickLabelInterpreter', 'none', 'FontSize', 10, ...
    'XLim', [reach(1) - 0.45 * width * (reach(1) < 0) - 0.02 * width, reach(2) + 0.45 * width], ...
    'XGrid', 'on', 'YGrid', 'off', 'Box', 'on', 'Color', 'w');
xlabel(ax, t('fig_xlabel'), 'Interpreter', 'none');
sides = intersect({'minus', 'plus', 'other'}, fieldnames(shown), 'stable');
if isempty(sides)
    legend(ax, 'off');
else
    legend(ax, cellfun(@(s) shown.(s), sides), cellfun(@(s) t(['fig_' s]), sides, 'UniformOutput', false), ...
        'Location', 'southoutside', 'Orientation', 'horizontal', 'Box', 'off');
end
title_ = sprintf(t('fig_title'), R.arch, gbd.ui.fmt(R.base.mass, lang, 'Decimals', 2));
title(ax, title_, 'Interpreter', 'none', 'FontSize', 11);
end

function s = percent(x, lang)
% A change [%] with its sign, one decimal (two below 0.1 %), the percent sign where lang
% writes it: +%5,2 and +5.2 %.
s = gbd.ui.fmt(abs(x), lang, 'Decimals', 1 + (abs(x) < 0.1 && x ~= 0));
if strcmp(lang, 'tr')
    s = ['%' s];
else
    s = [s ' %'];
end
if x > 0
    s = ['+' s];
elseif x < 0
    s = ['-' s];
end
end
