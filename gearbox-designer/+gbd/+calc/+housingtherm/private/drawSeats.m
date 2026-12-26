function title = drawSeats(ax, lang, H, A, in, row)
%DRAWSEATS The growth of every seat by finite elements beside the simple rule.
%   title = drawSeats(ax, lang, H, A, in, row) draws into the axes ax a line per bearing seat of
%   the housing H: a point for the growth of its bore in the solution A
%   (gbd.calc.housingtherm.warmHousing) and a ring for alpha D dT with its own temperature. in are
%   the inputs of the page, row the row of its table each seat has. Returns the title in lang 'tr'
%   or 'en'. The texts are in data/strings/housingtherm.csv.

s = H.seats;
at = find(~ismember({s.role}, {'pass', 'relief'}) & [s.x] > -1e-6);
n = numel(at);
fea = 1000 * A.grow(at);
simple = 1000 * in.alpha_1K * [s(at).D] .* (A.seatT(at) - in.T0_C);
y = n:-1:1;
hold(ax, 'on');
for k = 1:n
    plot(ax, [fea(k), simple(k)], [y(k) y(k)], '-', 'Color', [0.80 0.82 0.85], 'LineWidth', 2);
end
h = plot(ax, fea, y, 'o', 'MarkerSize', 7, 'MarkerFaceColor', [0.129 0.400 0.674], 'MarkerEdgeColor', 'w');
h(2) = plot(ax, simple, y, 'o', 'MarkerSize', 8, 'MarkerEdgeColor', [0.706 0.137 0.094], 'LineWidth', 1.5);
hold(ax, 'off');
names = cell(1, n);
for k = 1:n
    q = s(at(k));
    names{k} = sprintf(gbd.ui.str('housingtherm_seat', lang), gbd.ui.str(['housingfea_part_' q.part], lang), ...
        gbd.ui.str(['housingfea_role_' q.role], lang), gbd.ui.fmt(row(at(k)), lang));
end
set(ax, 'YTick', 1:n, 'YTickLabel', fliplr(names), 'YLim', [0.4, n + 0.6], 'FontSize', 8, 'TickLabelInterpreter', 'none', ...
    'XGrid', 'on');
x = [min([fea, simple]), max([fea, simple])];
xlim(ax, x + [-0.1 0.1] * max(diff(x), 1));
xlabel(ax, gbd.ui.str('housingtherm_fig_seats_x', lang), 'Interpreter', 'none');
legend(ax, h, {gbd.ui.str('housingtherm_fig_seats_fea', lang), gbd.ui.str('housingtherm_fig_seats_rule', lang)}, 'Location', ...
    'southoutside', 'Orientation', 'horizontal', 'Interpreter', 'none', 'Box', 'off');
title = gbd.ui.str('housingtherm_fig_seats_title', lang);
end
