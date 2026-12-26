function title = drawThrust(ax, lang, s, in)
%DRAWTHRUST The thrust over the airspeed, at the power of take-off and at that of cruise.
%   title = drawThrust(ax, lang, s, in) draws into the axes ax, for the result s of
%   gbd.calc.blade.solve, the thrust at the power, altitude and speed of rotation of take-off and
%   of cruise, the thrust no propeller of this diameter can exceed (gbd.phys.discThrust), the
%   flight points and the thrust the aircraft needs in them. Where the page would warn
%   (gbd.blade.trusted) the line is thin and dashed. Returns the title in lang 'tr' or
%   'en'. The texts are in data/strings/blade.csv.

say = @(key) gbd.ui.str(['blade_fig_' key], lang);
p = s.points;
colors = struct('takeoff', [0.902 0.624 0], 'cruise', [0.129 0.400 0.674]);
[h, words] = deal(gobjects(0), {});
thin = gobjects(0);
top = 0;
hold(ax, 'on');
for id = {'takeoff', 'cruise'}
    q = p(strcmp({p.id}, id{1}));
    A = gbd.blade.air(q.h);
    if strcmp(id{1}, 'takeoff')
        V = linspace(40 / 3.6, max(1.6 * q.V, 0.7 * in.bl_cr_V / 3.6), 10);
    else
        V = linspace(0.6 * q.V, 1.1 * q.V, 7);
    end
    [T, sure, ideal] = deal(nan(size(V)));
    for k = 1:numel(V)
        R = gbd.blade.atPower(s.P.B, struct('V', V(k), 'rpm', q.rpm, 'P', q.P, 'rho', A.rho, 'a', A.a, 'mu', A.mu));
        if R.found
            T(k) = R.T / 1000;
            if gbd.blade.trusted(R.outShare)
                sure(k) = T(k);
            end
        end
        ideal(k) = gbd.phys.discThrust(q.P, s.P.B.D, V(k), A.rho) / 1000;
    end
    if any(isfinite(T) & isnan(sure))
        thin = plot(ax, 3.6 * V, T, '--', 'Color', colors.(id{1}), 'LineWidth', 1);
    end
    h(end + 1) = plot(ax, 3.6 * V, sure, '-', 'Color', colors.(id{1}), 'LineWidth', 2.2); %#ok<AGROW>
    words{end + 1} = say(['thrust_' id{1}]); %#ok<AGROW>
    l = plot(ax, 3.6 * V, ideal, ':', 'Color', colors.(id{1}), 'LineWidth', 1.4);
    top = max([top, T, ideal]);
end
if ~isempty(thin)
    h(end + 1) = thin;
    words{end + 1} = say('thrust_outside');
end
h(end + 1) = l;
words{end + 1} = say('thrust_ideal');
h(end + 1) = plot(ax, 3.6 * [p.V], [s.P.R.T] / 1000, 'o', 'Color', [0.2 0.2 0.2], 'MarkerFaceColor', [0.2 0.2 0.2]);
words{end + 1} = say('thrust_point');
if any(isfinite([p.need]))
    h(end + 1) = plot(ax, 3.6 * [p.V], [p.need] / 1000, 'v', 'Color', [0.75 0.1 0.1], 'MarkerSize', 8, 'LineWidth', 1.6);
    words{end + 1} = say('thrust_need');
end
hold(ax, 'off');
grid(ax, 'on');
set(ax, 'XLim', [0, 1.12 * 3.6 * max([p.V])], 'YLim', [0, 1.05 * top]);
xlabel(ax, say('thrust_x'), 'Interpreter', 'none');
ylabel(ax, say('thrust_y'), 'Interpreter', 'none');
legend(ax, h, words, 'Location', 'northeast', 'Interpreter', 'none');
title = say('thrust_title');
end
