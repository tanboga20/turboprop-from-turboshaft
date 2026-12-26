function title = drawJoint(ax, lang, kind, data)
%DRAWJOINT The drawing of the shaft-hub calculator.
%   title = drawJoint(ax, lang, kind, data) draws into the axes ax and returns its title
%   in lang 'tr' or 'en':
%     kind 'bars'    the values of the checks of a spline or a key against their limits,
%                    side by side; data has the fields tr and en (the check labels),
%                    value and limit [MPa]
%     kind 'press'   the radial and hoop stress across the hub wall of a press fit,
%                    from the joint (r = D_F/2) to the outside (r = D_Aa/2), at the joint
%                    pressure p (the thick-walled cylinder under inner pressure, Lamé:
%                    sigma_r = p a²/(b² - a²) (1 - b²/r²), sigma_t = p a²/(b² - a²)
%                    (1 + b²/r²)); data has the fields DF, DAa [mm] and p [MPa]
%   Its texts come from data/strings/shafthub.csv.

str = @(key) gbd.ui.str(key, lang);
switch kind
    case 'bars'
        b = bar(ax, [data.value(:), data.limit(:)]);
        b(1).DisplayName = str('shafthub_fig_value');
        b(2).DisplayName = str('shafthub_fig_limit');
        xticks(ax, 1:numel(data.value));
        xticklabels(ax, data.(lang));
        ylabel(ax, str('shafthub_fig_mpa'));
        legend(ax, 'Location', 'southoutside', 'Orientation', 'horizontal');   % never on the bars
        title = str('shafthub_fig_title_bars');
    case 'press'
        a = data.DF / 2;
        b = data.DAa / 2;
        r = linspace(a, b, 60);
        k = data.p * a^2 / (b^2 - a^2);
        plot(ax, r, k * (1 + b^2 ./ r.^2), 'LineWidth', 1.5, 'DisplayName', str('shafthub_fig_hoop'));
        hold(ax, 'on');
        plot(ax, r, k * (1 - b^2 ./ r.^2), '--', 'LineWidth', 1.5, 'DisplayName', str('shafthub_fig_radial'));
        hold(ax, 'off');
        xlim(ax, [a, b]);
        xlabel(ax, str('shafthub_fig_r'));
        ylabel(ax, str('shafthub_fig_mpa'));
        legend(ax, 'Location', 'southoutside', 'Orientation', 'horizontal');
        title = str('shafthub_fig_title_press');
end
end
