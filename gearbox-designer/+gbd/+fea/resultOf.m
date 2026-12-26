function out = resultOf(r)
%RESULTOF A stored result in the form its page and its report take.
%   out = gbd.fea.resultOf(r) for a result r of gbd.fea.compute is what the calculator gave,
%   with one drawing, the stored picture, in place of all its drawings
%   (gbd.calc.validateOut).

out = r.out;
if ~isempty(r.picture)
    picture = r.picture;
    out.figures = {@(ax, lang) shown(ax, picture.(lang))};
end
end

function title = shown(ax, q)
% The picture in the axes, in its own proportions and without a frame.
file = [tempname '.png'];
remover = onCleanup(@() delete(file));
fid = fopen(file, 'w');
fwrite(fid, q.png);
fclose(fid);
[X, map] = imread(file);
image(ax, ind2rgb(X, map));
axis(ax, 'image', 'off');
title = q.title;
end
