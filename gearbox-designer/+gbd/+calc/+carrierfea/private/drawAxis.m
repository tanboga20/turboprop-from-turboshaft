function title = drawAxis(ax, lang, B, R, posts, flex)
%DRAWAXIS The drawing of the planet carrier tool: the pin axis over the face width.
%   title = drawAxis(ax, lang, B, R, posts, flex) draws into the axes ax the tangential
%   displacement [µm] of the pin axis against the position along the face width [mm], from
%   the end at plate A: that of the beams B (gbd.calc.carrierfea.carrierBeams) and, unless R
%   is empty, that of the finite elements (R.fine, and R.none without posts when the carrier
%   has them) with the straight line whose rise over the face width is the tilt. It returns
%   its title in lang 'tr' or 'en'. For flexible pins (flex) the axis is that of the seat in plate B, and the
%   line of B is what core and sleeve give back. Its texts come from data/strings/carrierfea.csv.

blue = [0.00 0.45 0.74];
red = [0.85 0.33 0.10];
grey = [0.45 0.45 0.45];
word = @(id) gbd.ui.str(['carrierfea_fig_' id], lang);
hold(ax, 'on');
h = gobjects(1, 0);
names = {};
if ~isempty(R)
    r = R.fine;
    b = r.z_mm(end);
    h(end + 1) = plot(ax, r.z_mm, r.ut_um, '-', 'Color', blue, 'LineWidth', 2);
    names{end + 1} = word('fea');
    line = polyval(polyfit(r.z_mm, r.ut_um, 1), [0 b]);
    h(end + 1) = plot(ax, [0 b], line, '--', 'Color', blue, 'LineWidth', 1);
    names{end + 1} = sprintf(word('fit'), gbd.ui.fmt(r.tilt_um, lang, 'Significant', 3));
    if posts && ~flex
        h(end + 1) = plot(ax, R.none.z_mm, R.none.ut_um, '-', 'Color', red, 'LineWidth', 1.5);
        names{end + 1} = sprintf(word('none'), gbd.ui.fmt(R.none.tilt_um, lang, 'Significant', 3));
    end
end
h(end + 1) = plot(ax, B.z_mm, B.ut_um, '-.', 'Color', grey, 'LineWidth', 1.5);
kind = {'beams', 'back'};
names{end + 1} = sprintf(word(kind{1 + flex}), gbd.ui.fmt(B.tilt_um, lang, 'Significant', 3));
hold(ax, 'off');
grid(ax, 'on');
xlim(ax, B.z_mm([1 end]));
kind = {'z', 'z_seat'};
xlabel(ax, word(kind{1 + flex}), 'Interpreter', 'none');
ylabel(ax, word('ut'), 'Interpreter', 'none');
legend(ax, h, names, 'Location', 'northeast', 'Interpreter', 'none');
kind = {'axis_title', 'seat_title'};
title = word(kind{1 + flex});
end
