function x = quill(q, z1, b, in)
%QUILL The floating shaft of a sun, as gbd.cad.plan.shaftPart takes it.
%   x = gbd.cad.plan.quill(q, z1, b, in): q the shaft of the design (L.quill: sh and its
%   length L), z1 [mm] the far face of the sun, where it ends, b the width of the sun. It
%   runs back over the length of the design, with a spline under the sun and one at the
%   engine end, as long as its diameter (assumption of the app: a plain proportion) or as
%   the room behind the housing.

z0 = z1 - q.L;
free = -gbd.cad.rule('running_clearance') - z0;
st = gbd.cad.plan.station(z1 - b, z1, 'spline');
if free > 0
    st = [gbd.cad.plan.station(z0, z0 + min(q.sh.d_o, free), 'spline'), st];
else
    st = [gbd.cad.plan.station(z0, z1 - b, 'free'), st];
end
x = struct('id', 'quill', 'sh', q.sh, 'stations', st, 'flange', [], 'xy', [0 0], 'src', 'L.quill.sh.', ...
    'mass', rgb_mass('shaft', in, q.sh.d_o, q.sh.d_i, q.L));
end
