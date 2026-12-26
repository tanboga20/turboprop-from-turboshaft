function name = drawSteps(ax, F, lang)
%DRAWSTEPS What more mass buys: the measure of the goal against the mass of the designs found.
%   name = gbd.goal.drawSteps(ax, F, lang) draws F (gbd.goal.search) in the axes ax and gives the
%   title of the drawing. Each design is a dot, the lightest one grey, the best for the goal
%   filled; the line joins the best designs of the mass steps. One measure on one axis; the
%   numbers stand in the table beside it.

T = @(key) gbd.ui.str(key, lang);
[INK, MUTED, BLUE] = deal([0.114 0.153 0.200], [0.357 0.400 0.459], [0.106 0.361 0.659]);
row = ['goal_measure_' F.goal.id];
measure = T('goalpage_doc_col_measure');
if isfield(gbd.ui.str(lang), row)
    measure = T(row);
end
unit = F.goal.unit;
label = measure;
if ~strcmp(unit, '–')
    label = [measure ' (' unit ')'];
end
name = sprintf(T('goalpage_head_chart'), lower(measure));
cla(ax);
hold(ax, 'on');
ref = F.reference;
s = F.steps(~isnan([F.steps.value]));
x = [ref.mass, s.mass];
y = [ref.value, s.value];
[x, order] = unique(x, 'stable');
y = y(order);
if numel(x) > 1
    plot(ax, x, y, '-', 'Color', BLUE, 'LineWidth', 1.5);
end
D = F.designs(~[F.designs.is_reference]);
mass = [ref.mass, D.mass];
value = [ref.value, D.value];
low = min(value);
high = max(value);
span = max(high - low, 0.02 * max(abs(high), eps));
for k = 1:numel(D)
    fill = [1 1 1];
    if any(strcmp(D(k).roles, 'best'))
        fill = BLUE;
    end
    plot(ax, D(k).mass, D(k).value, 'o', 'MarkerSize', 9, 'MarkerFaceColor', fill, 'MarkerEdgeColor', BLUE, 'LineWidth', 1.4);
end
plot(ax, ref.mass, ref.value, 'o', 'MarkerSize', 9, 'MarkerFaceColor', MUTED, 'MarkerEdgeColor', [1 1 1]);
text(ax, ref.mass, ref.value + 0.09 * span, ['  ' T('goalpage_step_lightest')], 'Color', MUTED, 'FontSize', 10, 'Interpreter', 'none');
best = find(arrayfun(@(d) any(strcmp(d.roles, 'best')), D), 1);
if ~isempty(best)
    text(ax, D(best).mass, D(best).value + 0.09 * span, T('goalpage_role_best'), 'Color', INK, 'FontSize', 10, ...
        'HorizontalAlignment', 'right', 'Interpreter', 'none');
end
hold(ax, 'off');
wide = max(max(mass) - min(mass), 0.05 * max(mass));
xlim(ax, [min(mass) - 0.08 * wide, max(mass) + 0.12 * wide]);
ylim(ax, [low - 0.15 * span, high + 0.25 * span]);
xlabel(ax, T('goalpage_chart_mass'), 'Color', MUTED, 'Interpreter', 'none');
ylabel(ax, label, 'Color', MUTED, 'Interpreter', 'none');
set(ax, 'Box', 'off', 'FontSize', 10, 'XColor', MUTED, 'YColor', MUTED, 'YGrid', 'on', 'GridColor', [0.85 0.87 0.90], 'GridAlpha', 1);
end
