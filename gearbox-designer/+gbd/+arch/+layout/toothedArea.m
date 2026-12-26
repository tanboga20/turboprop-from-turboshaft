function A = toothedArea(d, m, inside)
%TOOTHEDAREA The area inside the flanks of a gear (inside 1) or of a ring gear (-1) [mm^2].
%   A = gbd.arch.layout.toothedArea(d, m, inside): d is the pitch diameter and m the module [mm],
%   arrays that expand against each other. A tooth is 2.25 m high and as thick as at its middle,
%   0.125 m off the pitch circle.

A = pi / 4 * d.^2 - inside * (2.5 * pi - 2.25 * (pi + tan(pi / 9) / 2)) * m .* d / 2;
end
