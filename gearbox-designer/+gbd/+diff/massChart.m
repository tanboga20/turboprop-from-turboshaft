function title_ = massChart(ax, X, lang)
%MASSCHART The drawing of what each part adds to the difference in mass.
%   title_ = gbd.diff.massChart(ax, X, lang) draws the comparison X (gbd.diff.explain) into the
%   axes ax and returns the title in lang ('tr' or 'en'): one bar per part of the gearbox, the
%   part that changed most at the top and the total at the bottom, a part that became heavier
%   to the right and one that became lighter to the left, each with its change [kg] at its end.
%   The numbers are those of the table of the masses (gbd.diff.tables). Nothing is drawn
%   without two designs.

M = X.D.masses(1:end - 1);
[~, order] = sort(abs([M.delta]), 'descend');
M = [M(order), X.D.masses(end)];
names = cell(1, numel(M));
for k = 1:numel(M)
    if strcmp(M(k).name, 'total')
        names{k} = gbd.ui.str('diff_mass_total', lang);
    else
        names{k} = gbd.ui.upperFirst(gbd.ui.str(['diffwords_mass_part_' M(k).name], lang), lang);
    end
end
title_ = gbd.ui.str('diff_fig_masses', lang);
bars(ax, [M.delta], names, numel(M), lang);
title(ax, title_, 'Interpreter', 'none', 'FontSize', 11);
end
