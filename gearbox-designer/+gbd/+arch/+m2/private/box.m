function [m, env] = box(p1, p2, b1, b2, own, prop, in)
% The mass breakdown of a pair of stages with the parts p1 and p2 (stageParts) and the
% face widths b1 and b2, its own shafts own [kg] ([] for the lower bound) and the
% propeller shaft prop (gbd.arch.layout.boxMass), and its housing envelope env: a
% cylinder around the one axis, a = 0, D_z = max(D_h1, D_h2) + 30, L_g = (b_1 + 2 t_c1 +
% 30) + (b_2 + 2 t_c2 + 30) + 200.
parts = struct('sun1', p1.sun, 'planets1', p1.planets, 'ring1', p1.ring, 'carrier1', p1.carrier, ...
    'sun2', p2.sun, 'planets2', p2.planets, 'ring2', p2.ring, 'carrier2', p2.carrier);
env = struct('a', 0, 'D_h1', p1.D_h, 'D_h2', p2.D_h, 'D_z', max(p1.D_h, p2.D_h) + 30, ...
    'L_g', (b1 + 2 * p1.t_c + 30) + (b2 + 2 * p2.t_c + 30) + 200);
m = gbd.arch.layout.boxMass(parts, own, prop, env, in);
end
