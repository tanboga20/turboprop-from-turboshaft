function title = drawEfficiency(ax, lang, X, op)
%DRAWEFFICIENCY The second drawing of the efficiency calculator: efficiency against power.
%   title = drawEfficiency(ax, lang, X, op) draws into the axes ax the efficiency [%] of the
%   gearbox X (the form of designData) from 10 to 100 % of its power at the same speeds and
%   oil, and a mark at the share op.f_T with its value in the legend; returns its title in
%   lang 'tr' or 'en'. Its texts come from data/strings/efficiency.csv.

share = linspace(0.1, max(1, op.f_T), 19);
eta = arrayfun(@(f) at(X, op, f), share);
plot(ax, 100 * share, eta, 'LineWidth', 1.5);
hold(ax, 'on');
here = at(X, op, op.f_T);
h = plot(ax, 100 * op.f_T, here, 'o', 'MarkerFaceColor', [0.902 0.624 0], ...
    'MarkerEdgeColor', 'none');
hold(ax, 'off');
xlim(ax, [0, 104 * share(end)]);                          % the mark at the end is not cut
legend(ax, h, sprintf(gbd.ui.str('efficiency_fig_here', lang), gbd.ui.fmt(here, lang, 'Significant', 3)), ...
    'Location', 'southeast');
grid(ax, 'on');
xlabel(ax, gbd.ui.str('efficiency_fig_share', lang));
ylabel(ax, gbd.ui.str('efficiency_fig_eta', lang));
title = gbd.ui.str('efficiency_fig_title_eta', lang);
end

function e = at(X, op, f)
op.f_T = f;
D = evaluate(X, op);
e = 100 * D.eta;
end
