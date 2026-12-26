function r = compute(c)
%COMPUTE One finite element calculation of a gearbox, with everything its page shows of it.
%   r = gbd.fea.compute(c) for an element c of gbd.fea.casesOf is a struct with the fields of
%   c and
%     out      the result of the calculator (gbd.calc.<analysis>.compute) without its drawings
%              and its data functions, which hold the whole mesh
%     picture  the drawing that shows the result, a struct with tr and en, each with title and
%              png, the bytes of a PNG file; [] when there is no result to draw
%     seconds  how long the calculation took
%   A calculation can be stopped between two meshes: gbd.calc.shared.pace has the function
%   that is asked, and the error gbd:stopped ends it.

A = gbd.fea.analyses(c.analysis);
S = gbd.calc.(A.id).spec();
start = tic;
out = gbd.calc.(A.id).compute(c.in);
gbd.calc.validateOut(out, S);
r = c;
r.picture = [];
if numel(out.figures) >= A.picture
    for lang = {'tr', 'en'}
        [png, title] = drawn(out.figures{A.picture}, lang{1});
        r.picture.(lang{1}) = struct('title', title, 'png', png);
    end
end
out.figures = {};
out = rmfield(out, intersect({'data', 'solution'}, fieldnames(out)));
r.out = out;
r.seconds = toc(start);
end

function [png, title] = drawn(draw, lang)
% A drawing of a calculator as the bytes of a small PNG file, and its title: in a figure
% little wider than a card of the page, so that its texts can be read there.
fig = figure('Visible', 'off', 'Units', 'pixels', 'Position', [0 0 560 360], 'Color', 'w', ...
    'HandleVisibility', 'off');
closer = onCleanup(@() close(fig));
ax = axes('Parent', fig, 'FontSize', 11);
title = char(draw(ax, lang));
drawnow
for h = reshape(findobj(fig, 'Type', 'legend'), 1, [])      % a legend wider than the figure in more rows
    h.Units = 'pixels';
    while h.NumColumns > 1 && (h.Position(1) < 1 || h.Position(1) + h.Position(3) > 560)
        h.NumColumns = h.NumColumns - 1;
        drawnow
    end
end
if strcmp(lang, 'tr')                               % the numbers at the axes with a comma
    for a = reshape(findobj(fig, 'Type', 'axes'), 1, [])
        for r = {'XTick', 'YTick', 'ZTick'}
            words = a.([r{1} 'Label']);
            if strcmp(a.([r{1} 'LabelMode']), 'auto') && any(contains(cellstr(words), '.'))
                a.([r{1} 'Mode']) = 'manual';
                a.([r{1} 'Label']) = strrep(cellstr(words), '.', ',');
            end
        end
    end
end
file = [tempname '.png'];
remover = onCleanup(@() delete(file));
exportgraphics(fig, file, 'Resolution', 130);
[X, map] = rgb2ind(imread(file), 128, 'nodither');  % a third of the size, the same picture
imwrite(X, map, file);
fid = fopen(file, 'r');
png = fread(fid, Inf, '*uint8').';
fclose(fid);
end
