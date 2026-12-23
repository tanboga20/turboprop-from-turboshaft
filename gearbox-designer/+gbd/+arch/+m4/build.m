function [L, why] = build(in, t, s, ~, made)
%BUILD The design of M4 with the tooth set and the sized stage given.
%   L = gbd.arch.m4.build(in, t, s)
%   [L, why] = gbd.arch.m4.build(in, t, s, e_min, made)
%
%   The handle build of the architecture (gbd.arch.catalog). in are its legacy-form inputs,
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
    L = design(t, s, quill, prop, m_sun, in);
end
end

function L = design(t, s, quill, prop, m_sun, in)
% A valid design of M4 from its tooth set t, its stage s and its two shafts: the mass
% breakdown of the rough model (rgb_mass; the tail of the propeller shaft, its bearings,
% the housing, the accessory drives and the misc share by gbd.arch.layout.boxMass), the
% housing envelope and the key.
[ring, D_h] = rgb_mass('ring', in, s.dr, s.m, s.b);
[carrier, t_c] = rgb_mass('carrier', in, s.ds, s.dp, s.brg.d_pin, t.N, s.b);
parts = struct('sun', m_sun, 'planets', t.N * s.m_planet, 'ring', ring, 'carrier', carrier);
env = struct('a', 0, 'D_h', D_h, 'D_z', D_h + 30, 'L_g', (s.b + 2 * t_c + 30) + 200);
mass = gbd.arch.layout.boxMass(parts, rgb_mass('shaft', in, quill.sh.d_o, quill.sh.d_i, quill.L), prop, env, in);
key = struct('mass', mass.total, 'ratio', t.i, 'ratio_err', abs(t.i / in.i_target - 1), ...
    'hunt', t.hunt_sp && t.hunt_pr, 'v', s.r_sp.v, 'v_max', vMax(), 'offset', NaN);
L = struct('t', t, 's', s, 'quill', quill, 'prop', prop, 'mass', mass, 'env', env, 'key', key);
end
