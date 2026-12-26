function [L, why] = build(in, t, s, ~, made)
%BUILD The design of M4 with the tooth set and the sized stage given.
%   L = gbd.arch.m4.build(in, t, s)
%   [L, why] = gbd.arch.m4.build(in, t, s, e_min, made)
%
%   The handle build of the architecture (gbd.arch.catalog). in are its sizing inputs,
%   t the tooth set (L.t of a design: zs, zp, zr, N, i, gap, hunt_sp, hunt_pr) and s its
%   stage in a cell, {s} (gbd.arch.stage.planetarySize, gbd.arch.stage.variant). e_min, the
%   smallest axis offset, is not read: M4 is coaxial. L is the design as gbd.arch.m4.run
%   keeps it (its header lists the fields): the two shafts, the mass, the envelope and the
%   key; [] when a shaft finds no diameter, a bearing exceeds DN_max, a shaft misses its
%   critical speed margin or the sun does not fit on its shaft. why is then the cause and
%   its reading, {cause, reading} (gbd.arch.layout.shaftFailure), else {}. The limits of the
%   selection, the pitch line speed and the offset, are not checked here: they stand in the
%   key.
%   made (optional) is a struct with what the caller already has: prop, a cell with the two
%   outputs of gbd.arch.layout.propShaft(in), the same for every design of M4.

if nargin > 4 && isfield(made, 'prop')
    [prop, top] = made.prop{:};
else
    [prop, top] = gbd.arch.layout.propShaft(gbd.arch.layout.forShaft(in, 'prop'));
end
s = s{1};
L = [];
m_sun = rgb_mass('sun', in, s.ds, s.b);
[quill, qtop] = gbd.arch.layout.quillShaft(in.T_PT, in.n_PT, s.b + quillExtra(), m_sun, ...
    gbd.arch.layout.forShaft(in, 'quill'));
why = gbd.arch.layout.shaftFailure(struct('name', 'in', 'x', quill, 'top', qtop), prop, top, in, sunOf(s));
if isempty(why)
    L = design(t, s, quill, prop, in);
end
end

function L = design(t, s, quill, prop, in)
% A valid design of M4 from its tooth set t, its stage s and its two shafts, with its envelope,
% its mass (gbd.arch.layout.drawnMass) and its key.
[~, D_h] = gbd.arch.stage.ringMass(in, s.dr, s.m, s.b);
[~, t_c] = rgb_mass('carrier', in, s.ds, s.dp, s.brg.d_pin, t.N, s.b);
env = struct('a', 0, 'D_h', D_h, 'D_z', D_h + 30 + gbd.arch.layout.sumpGrowth(in), 'L_g', (s.b + 2 * t_c + 30) + 200);
L = struct('t', t, 's', s, 'quill', quill, 'prop', prop, 'mass', [], 'env', env, 'key', []);
L.mass = gbd.arch.layout.drawnMass('M4', L, in);
L.key = struct('mass', L.mass.total, 'ratio', t.i, 'ratio_err', abs(t.i / in.i_target - 1), ...
    'hunt', t.hunt_sp && t.hunt_pr, 'v', s.r_sp.v, 'v_max', vMax(), 'offset', NaN);
end
