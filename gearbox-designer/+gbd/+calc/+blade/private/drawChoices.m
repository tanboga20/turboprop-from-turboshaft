function title = drawChoices(ax, lang, s)
%DRAWCHOICES What another number of blades or another diameter would change.
%   title = drawChoices(ax, lang, s) draws into the axes ax, for the result s of
%   gbd.calc.blade.solve, the change of the efficiency in the main use and of the take-off thrust,
%   in percent of the value now, with one blade less or more and a diameter 5 % smaller or larger
%   (gbd.blade.variants: a new blade is calculated for each). Returns the title in lang 'tr' or
%   'en'. The texts are in data/strings/blade.csv.

say = @(key) gbd.ui.str(['blade_fig_' key], lang);
L = gbd.blade.variants(s.ask, s.P);
n = numel(L);
Y = zeros(n, 2);
out = s.P.R(1).outShare;                 % the least sure take-off of those compared
names = cell(1, n);
for k = 1:n
    Y(k, :) = 100 * [L(k).P.mean / s.P.mean, L(k).P.R(1).T / s.P.R(1).T] - 100;
    out = max(out, L(k).P.R(1).outShare);
    if any(strcmp(L(k).id, {'fewer', 'more'}))
        names{k} = sprintf(say('choices_blades'), L(k).blades);
    else
        names{k} = sprintf(say('choices_D'), gbd.ui.fmt(L(k).D, lang, 'Significant', 3));
    end
end
h = bar(ax, Y, 'EdgeColor', 'none');
h(1).FaceColor = [0.129 0.400 0.674];
h(2).FaceColor = [0.902 0.624 0];
grid(ax, 'on');
set(ax, 'XTick', 1:n, 'XTickLabel', names, 'TickLabelInterpreter', 'none', 'XLim', [0.5, n + 0.5], ...
    'YLim', [min([Y(:); 0]) - 1, max([Y(:); 0]) + 1]);
ylabel(ax, say('choices_y'), 'Interpreter', 'none');
words = {say('choices_eta'), say('choices_T')};
if ~gbd.blade.trusted(out)
    words{2} = say('choices_T_outside');
end
legend(ax, h, words, 'Location', 'southoutside', 'Orientation', 'horizontal', ...
    'Interpreter', 'none', 'Box', 'off');
title = say('choices_title');
end
