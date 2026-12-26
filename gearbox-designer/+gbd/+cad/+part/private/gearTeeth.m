function [p, V] = gearTeeth(p, opts, G, g, z0, run)
%GEARTEETH The teeth of a gear or a ring: data, parameters, features, surfaces.
%   [p, V] = gearTeeth(p, opts, G, g, z0, run) fills p.gear and adds the parameters, the
%   features that cut the teeth, the surfaces teeth, face_a and face_b and the reference
%   REF_A at face_a. G and g as gearInput gives them, z0 the first tooth face, run as the
%   header of gbd.cad.part.gear describes. V [mm³] is the volume of the z tooth spaces.

z1 = z0 + G.b;
p.gear = struct('z', G.z, 'mn', G.mn, 'alpha_n', G.alpha_n, 'beta', G.beta, 'hand', G.hand, ...
    'x', G.x, 'b', G.b, 'd', 2 * g.r, 'da', 2 * g.ra, 'df', 2 * g.rf, 'db', 2 * g.rb, ...
    'internal', g.internal, 'mate', G.mate);
p = gearParam(p, opts, 'z', G.z, '–');
p = gearParam(p, opts, 'mn', G.mn, 'mm');
p = gearParam(p, opts, 'alpha_n', G.alpha_n, '°');
p = gearParam(p, opts, 'beta', G.beta, '°');
p = gearParam(p, opts, 'x', G.x, '–');
p = gearParam(p, opts, 'b', G.b, 'mm');
if ~isempty(G.da)
    p = gearParam(p, opts, 'da', G.da, 'mm');
end

S = gbd.cad.toothSpace(g, G.z);
V = G.z * S.area * G.b;
cut = struct('points', S.tool, 'edges', S.toolEdges, 'z0', z0, 'z1', z1, 'run', run);
step = 360 / G.z;
if G.beta == 0
    p.features = [feature('Space', 'Pocket', 'PartBody', 1, cut), ...
        feature('Teeth', 'CircPattern', 'PartBody', G.z, struct('of', 'Space', 'step_deg', step))];
else
    cut.radius = g.r;
    cut.lead = 2 * pi * g.r / tand(G.beta);
    cut.hand = G.hand;
    p.features = [feature('SpaceSolid', 'CloseSurface', 'Tool', 1, cut), ...
        feature('SpacePattern', 'CircPattern', 'Tool', G.z, struct('of', 'SpaceSolid', 'step_deg', step)), ...
        feature('Teeth', 'Remove', 'PartBody', 1, struct('of', 'Tool'))];
end
p.surfaces = [gearSurface('teeth', 'gear_teeth', 2 * g.ra, z0, z1), ...
    gearSurface('face_a', 'gear_face', NaN, z0, z0), gearSurface('face_b', 'gear_face', NaN, z1, z1)];
p.refs(end + 1) = struct('name', 'REF_A', 'type', 'plane', 'z', z0, 'use', 'axial');
end

function f = feature(name, type, body, count, args)
f = struct('name', name, 'type', type, 'body', body, 'count', count, 'args', args);
end
