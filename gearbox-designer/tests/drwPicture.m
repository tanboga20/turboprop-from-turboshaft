function drwPicture(sheet, file, dpi)
%DRWPICTURE A sheet as a picture, drawn from its elements, views and dimensions.
%   drwPicture(sheet, file) writes the PNG file of a sheet of gbd.cad.drawingPlan at 110 dots
%   per inch; drwPicture(sheet, file, dpi) at another resolution.
%
%   Shared helper of the tests (not a test itself).

if nargin < 3
    dpi = 110;
end
mm = gbd.cad.drw.rules().mm;
W = sheet.paper;
f = figure('Visible', 'off', 'Color', 'w', 'Units', 'centimeters', 'Position', [1 1 W / 10]);
done = onCleanup(@() close(f));
ax = axes(f, 'Position', [0 0 1 1], 'XLim', [0 W(1)], 'YLim', [0 W(2)], 'Visible', 'off', 'Clipping', 'off');
hold(ax, 'on');
p = sheet.prims;
for v = sheet.views
    p = [p, gbd.cad.drw.viewPrims(v, mm)]; %#ok<AGROW>
end
for d = sheet.dims
    [q, t] = gbd.cad.drw.dimPrims(d, mm);
    p = [p, q]; %#ok<AGROW>
    write(ax, t.at, t.text, t.h, 'cm', 90 * t.turned);
end
lines = strcmp({p.type}, 'line');
for w = unique([p.lw])
    xy = {p(lines & [p.lw] == w).p};
    if ~isempty(xy)
        xy = cellfun(@(q) [q; NaN NaN], xy, 'UniformOutput', false);
        xy = vertcat(xy{:});
        plot(ax, xy(:, 1), xy(:, 2), 'k', 'LineWidth', w * 72 / 25.4);
    end
end
for q = p(~lines)
    switch q.type
        case 'text'
            write(ax, q.p, q.text, q.h, q.anchor, 0);
        case 'circle'
            a = linspace(0, 360, 181);
            plot(ax, q.p(1) + q.r * cosd(a), q.p(2) + q.r * sind(a), 'k', 'LineWidth', q.lw * 72 / 25.4);
        case 'arc'
            a = linspace(q.a0, q.a1, 2 + ceil((q.a1 - q.a0) / 3));
            plot(ax, q.p(1) + q.r * cosd(a), q.p(2) + q.r * sind(a), 'k', 'LineWidth', q.lw * 72 / 25.4);
    end
end
exportgraphics(ax, file, 'Resolution', dpi);
end

function write(ax, at, s, h, anchor, turn)
across = struct('l', 'left', 'c', 'center', 'r', 'right');
up = struct('b', 'baseline', 'm', 'middle', 't', 'cap');
[~, size] = gbd.cad.drw.textWidth(s, h);
text(ax, at(1), at(2), s, 'FontName', 'Arial', 'FontSize', size * 72 / 25.4, 'Rotation', turn, 'Interpreter', 'none', ...
    'HorizontalAlignment', across.(anchor(1)), 'VerticalAlignment', up.(anchor(2)));
end
