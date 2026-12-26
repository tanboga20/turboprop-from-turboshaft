function title = drawFracture(ax, lang, r, h)
%DRAWFRACTURE The stress below the surface of a tooth against what its steel can carry there.
%   title = drawFracture(ax, lang, r, h) draws into the axes ax, over the depth, the local
%   equivalent shear stress r.curve.tau of gbd.calc.film.fracture and the stress allowed, 0.8
%   times the permissible one less the 0.04 the exposure always adds, the depth h.CHD the layer
%   ends at and the place with the greatest exposure. The stress begins at the half width of the
%   contact, where the document begins to judge. Where the compression left by hardening
%   cancels the load the drawing says so. Returns the title in lang 'tr' or 'en'.
%   Texts: data/strings/film.csv.

say = @(key, varargin) sprintf(gbd.ui.str(['film_fig_' key], lang), varargin{:});
blue = [0.129 0.400 0.674];
red = [0.698 0.133 0.133];
grey = [0.35 0.40 0.47];
C = r.curve;
allowed = (r.limit - 0.04) * C.per;
to = min(C.y(end), max(2.5 * h.CHD, 1.6 * r.y));
top = 1.15 * max(allowed);
hold(ax, 'on');
p = plot(ax, C.y, allowed, '-', 'Color', red, 'LineWidth', 1.6);
from = C.y >= 4 * r.rho * r.p / r.P.Er;      % nearer the surface pitting decides, not this check
p(2) = plot(ax, C.y(from), C.tau(from), '-', 'Color', blue, 'LineWidth', 1.8);
p(3) = plot(ax, h.CHD * [1 1], [0 top], '--', 'Color', grey, 'LineWidth', 1.3);
plot(ax, r.y, r.tau, 'o', 'Color', blue, 'MarkerFaceColor', blue, 'MarkerSize', 7, 'HandleVisibility', 'off');
text(ax, r.y, r.tau + 0.04 * top, say('percent', gbd.ui.fmt(round(100 * r.A), lang)), 'FontSize', 9, 'Color', [0.27 0.32 0.38], ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Interpreter', 'none');
free = C.y(from & C.tau == 0 & C.y < r.y);
if ~isempty(free)                           % the load's stress is cancelled there: say by what
    text(ax, (free(1) + free(end)) / 2, 0.03 * top, {say('free_1'), say('free_2')}, 'FontSize', 8, 'Color', grey, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Interpreter', 'none');
end
hold(ax, 'off');
xlim(ax, [0 to]);
ylim(ax, [0 top]);
xlabel(ax, say('depth'));
ylabel(ax, say('stress'));
grid(ax, 'on');
legend(ax, p, {say('strength'), say('load'), say('layer')}, 'Location', 'southoutside', 'Orientation', 'horizontal');
title = say('fracture_title');
end
