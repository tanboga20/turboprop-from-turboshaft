function [x, sized] = quill(q, z1, b, in)
%QUILL The floating shaft of a sun, as gbd.cad.plan.shaftPart takes it.
%   [x, sized] = gbd.cad.plan.quill(q, z1, b, in): q the shaft of the design (L.quill: sh and its
%   length L), z1 [mm] the far face of the sun, where it ends, b the width of the sun. It
%   runs back over the length of the design, with a spline under the sun and one at the
%   engine end behind the housing (gbd.cad.plan.inputSpline, which gives sized as well).

[z0, L, sized] = gbd.cad.plan.inputSpline('quill', in, q.sh, z1 - q.L, -gbd.cad.rule('running_clearance'));
st = [gbd.cad.plan.station(z0, z0 + L, 'spline'), gbd.cad.plan.station(z1 - b, z1, 'spline')];
x = struct('id', 'quill', 'sh', q.sh, 'stations', st, 'flange', [], 'xy', [0 0], 'src', 'L.quill.sh.', ...
    'mass', rgb_mass('shaft', in, q.sh.d_o, q.sh.d_i, q.L));
end
