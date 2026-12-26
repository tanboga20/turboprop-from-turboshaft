function [h, least] = elementSize(H)
%ELEMENTSIZE The element size for a housing.
%   [h, least] = gbd.calc.housingfea.elementSize(H):
%   The element size the tool takes for the housing H and the least it accepts [mm]
%   (assumptions of the app: elements shorter than half the reach of the edge bending, longer
%   where the half would get more than about 45 000 nodes and take over a minute; the least
%   takes some minutes).

p = gbd.calc.housingfea.outlinePoints(H.outline);
walls = 2 + (H.plate > 0) + numel(H.walls) + nnz(strcmp({H.seats.role}, 'ring'));
section = polyarea(p(:, 1), p(:, 2));
area = sum(vecnorm(diff(p).')) * H.L + walls * section;
for len = [H.nose, H.back]                       % a nose with its end wall
    area = area + (len > 0) * pi * H.nose_d * (len + H.nose_d / 4);
end
bend = sqrt(sqrt(section / pi) * H.wall);        % how far the bending at an edge of the shell reaches
h = round(2 * max(sqrt(area / 3200), 0.45 * bend)) / 2;
least = h / 1.5;
end
