function [L, why] = build(in, t, s, ~, ~)
%BUILD The design of M0 with the tooth set and the sized stage given.
%   [L, why] = gbd.arch.m0.build(in, t, s)
%
%   The handle build of the architecture (gbd.arch.catalog). in are its legacy-form inputs,
%   t the tooth set (L.t of a design: z1, z2, u, hunt, near) and s its stage in a cell, {s}
%   (gbd.arch.stage.parallelSize, gbd.arch.stage.variant). L is the design as
%   gbd.arch.m0.run keeps it (its header lists the fields); [] when a shaft finds no
%   diameter, a bearing exceeds DN_max, a shaft misses its critical speed margin or a gear
%   does not fit on its shaft. why is then the cause and its reading
%   (gbd.arch.layout.shaftFailure), else {}. The limits of the selection, the pitch line
%   speed and the smallest axis offset, are not checked here: they stand in the key.

s = s{1};
L = [];
[inp, itop] = pinionShaft(s, in);
[prop, ptop] = propellerShaft(s, in);
why = gbd.arch.layout.shaftFailure(struct('name', 'in', 'x', inp, 'top', itop), prop, ptop, in, gearsOf(s));
if isempty(why)
    L = design(t, s, inp, prop, in);
end
end

function [x, top] = pinionShaft(s, in)
% The input shaft: the pinion of stage s midway between two rollers of span
% b + span1_extra, its forces at the rated torque in two planes (the couple of the
% axial force at the pitch radius in the second), the pinion its disc (rgb_layout's
% input shaft).
L1 = s.b + in.span1_extra;
r = s.r;
loads = struct('x', L1 / 2, 'F1', r.Ft, 'F2', r.Fr, 'C1', 0, 'C2', r.Fa * s.g.d1 / 2 / 1e3);
disc = struct('x', L1 / 2, 'm', rgb_mass('pinion', in, s.g.d1, s.b));
[x, top] = gbd.arch.layout.gearShaft(loads, r.Fa, in.T_PT, in.n_PT, L1, disc, ...
    gbd.arch.layout.forShaft(in, 'inp'));
end

function [x, top] = propellerShaft(s, in)
% The propeller shaft that carries the gear of stage s: the mesh forces in two planes
% (the couple of the axial force at the gear's pitch radius in the second), the gear its
% disc.
r = s.r;
loads = struct('F1', r.Ft, 'F2', r.Fr, 'C1', 0, 'C2', r.Fa * s.g.d2 / 2 / 1e3);
[x, top] = gbd.arch.layout.gearPropShaft(loads, r.Fa, rgb_mass('gear2', in, s.g.d2, s.b), ...
    gbd.arch.layout.forShaft(in, 'prop'));
end

function L = design(t, s, inp, prop, in)
% A valid design of M0 from its tooth set t, its stage s and its two shafts: the mass
% breakdown of the rough model (rgb_mass: the pinion and the gear, the pinion shaft
% b + span1_extra + 60 long with its two rollers and QJ, then the tail of
% gbd.arch.layout.boxMass), the stadium housing and the key.
parts = struct('pinion', rgb_mass('pinion', in, s.g.d1, s.b), 'gear', rgb_mass('gear2', in, s.g.d2, s.b));
env = struct('a', s.g.a, 'D_z', s.g.d2 + 2 * s.mn + 30, 'L_g', (s.b + 60) + 200);
own = rgb_mass('shaft', in, inp.sh.d_o, inp.sh.d_i, s.b + in.span1_extra + 60);
mass = gbd.arch.layout.boxMass(parts, own, prop, env, in, inp.sh.d_o);
key = struct('mass', mass.total, 'ratio', t.u, 'ratio_err', abs(t.u / in.i_target - 1), ...
    'hunt', t.hunt, 'v', s.r.v, 'v_max', vMax(), 'offset', s.g.a);
L = struct('t', t, 's', s, 'inp', inp, 'prop', prop, 'mass', mass, 'env', env, 'key', key);
end
