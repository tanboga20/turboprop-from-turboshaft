function [heads, data] = triedRows(G, lang)
%TRIEDROWS The best designs of the goals tried with the same inputs, side by side.
%   [heads, data] = gbd.tools.design.triedRows(G, lang) for a struct array G with the fields goal
%   (gbd.goal.catalog) and design (of gbd.goal.search): a row per goal with its design and its
%   value for every measure, '—' for one that was not calculated.

T = @(key) gbd.ui.str(key, lang);
ids = {'mass', 'efficiency', 'overhaul', 'size', 'margin', 'cost', 'quiet'};
heads = [{T('goalpage_col_goal'), T('goalpage_col_design')}, cellfun(@(id) T(['goal_measure_' id]), ids, 'UniformOutput', false)];
g = gbd.goal.catalog();
C = gbd.arch.catalog();
data = cell(numel(G), numel(heads));
for k = 1:numel(G)
    d = G(k).design;
    w = gbd.arch.byCode(C, d.arch).describe(d.L, lang);
    data(k, 1:2) = {G(k).goal.(['name_' lang]), gbd.ui.prose([d.arch ': ' w.teeth], 'plain')};
    for j = 1:numel(ids)
        x = NaN;
        if isfield(d.M, ids{j})
            x = d.M.(ids{j}).value;
        end
        data{k, j + 2} = gbd.ui.amountText(x, g(strcmp({g.id}, ids{j})).unit, lang, 3);
    end
end
end
