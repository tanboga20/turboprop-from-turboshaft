function title = drawForces(ax, lang, forces)
%DRAWFORCES The drawing of the bolted joint calculator: its forces side by side.
%   title = drawForces(ax, lang, forces) draws into the axes ax one bar per force [N] of
%   forces, in this order: F_M,min, F_M, F_S, F_0.2 and, in the flange mode, F_K,req;
%   returns its title in lang 'tr' or 'en'. Its texts come from data/strings/bolt.csv.

names = cellfun(@(id) gbd.ui.str(['bolt_bar_' id], lang), {'F_Mmin', 'F_M', 'F_S', 'F_02', 'F_Kreq'}, ...
    'UniformOutput', false);
n = numel(forces);
bar(ax, 1:n, forces, 0.6);
xticks(ax, 1:n);
xticklabels(ax, names(1:n));
xlim(ax, [0.4, n + 0.6]);
ylabel(ax, gbd.ui.str('bolt_fig_y', lang));
grid(ax, 'on');
title = gbd.ui.str('bolt_fig_title', lang);
end
