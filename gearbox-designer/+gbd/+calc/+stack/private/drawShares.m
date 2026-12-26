function title = drawShares(ax, lang, share, names)
%DRAWSHARES The part of each contributor in the spread of a tolerance chain.
%   title = drawShares(ax, lang, share, names) draws into the axes ax a horizontal bar per
%   contributor, its share of the RSS sum of squares [%], in the order of the chain from
%   the top; names is a cell of {tr, en}. Returns its title in lang 'tr' or 'en'.

at = 1 + strcmp(lang, 'en');
barh(ax, 1:numel(share), 100 * share, 0.6);
set(ax, 'YDir', 'reverse', 'YTick', 1:numel(share), 'TickLabelInterpreter', 'none', ...
    'YTickLabel', cellfun(@(n) n{at}, names(:).', 'UniformOutput', false));
ylim(ax, [0.4, numel(share) + 0.6]);
xlabel(ax, gbd.ui.str('stack_fig_share', lang));
title = gbd.ui.str('stack_fig_share_title', lang);
end
