function [f, turn, hold] = planetTilt(X, C, s, q)
%PLANETTILT The misalignments of the meshes of a planet carrier behind its coupling.
%   f = gbd.calc.housingfea.planetTilt(X, C, s, q): X a struct array, one element per load case,
%   with the fields J, G and P that gbd.calc.housingfea.tiltThrough takes, as
%   gbd.calc.housingfea.compute hands them out in out.tilt. C [µm] is the crown of the planets
%   (0), s how many times wider their teeth are (1), q the share of the tilt of housing and
%   shaft (1); what the gaps of the bearings add to it (still) stays as it is. f [µm] has a value per load case and mesh, the meshes of the first case first. The tilt that the
%   carrier leaves its planets (x.G.rest [µm]) is in it: each planet comes to where the two add up.
%   It takes a few hundredths of a second: the housing is solved already.
%   [f, turn, hold] = ... also the largest angle a joint of the coupling takes [rad] and the largest
%   moment with which its mount holds a planet [N m], over all load cases.

if nargin < 2
    C = 0;
end
if nargin < 3
    s = 1;
end
if nargin < 4
    q = 1;
end
f = [];
[turn, hold] = deal(0, NaN);
for x = reshape(X, 1, [])
    [J, G] = deal(x.J, x.G);
    if ~isfield(J, 'still')                          % a balance without gaps
        [J.still, J.still_side] = deal([0 0]);
        [G.still] = deal([0 0]);
    end
    [J.shaft, J.side] = deal(J.still + (J.shaft - J.still) * q, J.still_side + (J.side - J.still_side) * q);
    for k = 1:numel(G)
        [G(k).w, G(k).width, G(k).slope, G(k).crown] = deal(G(k).w / s, G(k).width * s, G(k).still + (G(k).slope - G(k).still) * q, C);
    end
    r = gbd.calc.housingfea.tiltThrough(J, G, x.P);
    f = [f, abs(r.f) + [G.rest]]; %#ok<AGROW>
    turn = max(turn, r.turn);
    hold = max(hold, r.hold);
end
end
