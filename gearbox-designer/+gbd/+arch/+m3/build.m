function [L, why] = build(in, t, s, e_min, made)
%BUILD The design of M3 with the tooth sets and the sized stages given.
%   L = gbd.arch.m3.build(in, t, s)
%   [L, why] = gbd.arch.m3.build(in, t, s, e_min, made)
%
%   The handle build of the architecture (gbd.arch.catalog). in are its legacy-form inputs,
%   t the tooth counts (a struct with z1, z2, z3 and z4, such as L.t of a design) and s the
%   two stages, {s1, s2} (gbd.arch.stage.parallelSize, gbd.arch.stage.variant), the first
%   sized at the torque of one path, the second at the largest torque and speed of its
%   pairs (gbd.arch.stage.sizingPoint, two paths). e_min is the smallest axis offset
%   offset_min_mm (NaN by default: none): the offset is the smallest that meets the rules of
%   gbd.arch.m3.offset and reaches it. L is the design as gbd.arch.m3.run keeps it (its
%   header lists the fields and how the offset follows the input shaft's bearing); [] when
%   there is no offset, a shaft finds no diameter, a bearing exceeds DN_max, a shaft misses
%   its critical speed margin, a gear does not fit on its shaft or a tip comes too near a
%   part it passes. why is then the cause and its reading, {cause, reading}
%   (gbd.arch.select.causes: layout, offset, shaft, DN, critical, fit, tip), else {}. The
%   pitch line speed limits are not checked here: they stand in the key.
%   made (optional) is a struct with what the caller already has, each field optional:
%     g        the offset found with the tip circle of the input pinion (offsetOf)
%     p0       the propeller shaft without the gear's loads (gbd.arch.layout.propShaft)
%     modules  the module list the second stage was sized from (L.modules2), in.modules by
%              default

if nargin < 4 || isempty(e_min)
    e_min = NaN;
end
if nargin < 5
    made = struct();
end
r = gbd.arch.m3.ranges();
[a, b] = s{:};
[t1, t2] = deal(struct('zp', t.z1, 'zg', t.z2, 'i', t.z2 / t.z1), struct('zp', t.z3, 'zg', t.z4, 'i', t.z4 / t.z3));
L = [];
if isfield(made, 'g')
    g = made.g;
else
    [g, top] = offsetOf(t1, t2, a, b, r, e_min);
    if isnan(g.e)
        why = {'layout'};
        if top < e_min                      % NaN: no offset without the limit either
            why = {'offset', gbd.arch.select.reading({'e', top, '>=', e_min, 'mm'})};
        end
        return
    end
end
[inp, itop] = inputShaft(a, g, in);         % g found with d_a1 at the input axis
for pass = 1:4                              % the output gear's tip clears the input bearing
    if isempty(inp)
        break
    end
    cl = tipClearance(a, b, g, inp.sh.d_o, Inf);
    if cl(3) >= r.c_min
        break
    end
    g2 = offsetOf(t1, t2, a, b, r, e_min, bearingOD(inp.sh.d_o));
    if isnan(g2.e)
        break
    end
    g = g2;                                 % the offset again, with this bearing at the input axis
    [inp, itop] = inputShaft(a, g, in);
end
if ~isempty(inp)                            % the bearing of the design: that of the input shaft as
    g.D_in = bearingOD(inp.sh.d_o);         % sized last, whose clearance tipFailure checks (cause
end                                         % tip, as after the last pass)
[mid, mtop, prop, ptop] = deal([]);
if ~isempty(inp)                            % the shafts are checked in turn
    [mid, mtop] = idlerShaft(a, b, t1.i, g, in);
end
if ~isempty(mid)
    [prop, ptop] = propellerShaft(b, g, in);
end
why = gbd.arch.layout.shaftFailure(struct('name', {'in', 'mid'}, 'x', {inp, mid}, 'top', {itop, mtop}), ...
    prop, ptop, in, gearsOf(a, b));
if isempty(why)
    why = tipFailure(a, b, g, inp, prop, r);
end
if ~isempty(why)
    return
end
if isfield(made, 'p0')
    p0 = made.p0;
else
    p0 = gbd.arch.layout.propShaft(in);
end
from2 = in.modules;
if isfield(made, 'modules')
    from2 = made.modules;
end
L = design(t1, t2, a, b, g, inp, mid, prop, lowerBound(a, b, g, p0, in), in, from2);
end

function why = tipFailure(s1, s2, g, inp, prop, r)
% {} when the tips clear the parts they pass by c_min modules (tipClearance), else the
% cause tip with the reading of the nearest.
c = tipClearance(s1, s2, g, inp.sh.d_o, prop.sh.d_o);
why = {};
if any(c < r.c_min)
    why = {'tip', gbd.arch.select.reading({'c_2,prop', c(1), '>=', r.c_min, '–'; ...
        'c_3,in', c(2), '>=', r.c_min, '–'; 'c_4,in', c(3), '>=', r.c_min, '–'}, {'prop'; 'in'; 'in'})};
end
end

function [x, top] = inputShaft(s, g, in)
% The input shaft: the input pinion of stage s midway between two rollers of span
% b_1 + span1_extra (rgb_layout's first-stage shaft), loaded by the resultant of its two
% meshes with the idlers at ±α from the line of centres OP: 2|cos α| times the
% tangential and separating forces of one mesh, their components across OP cancelling;
% no axial force (spur); the pinion its disc.
L1 = s.b + in.span1_extra;
k = 2 * abs(cos(g.alpha));
loads = struct('x', L1 / 2, 'F1', k * s.r.Ft, 'F2', k * s.r.Fr, 'C1', 0, 'C2', 0);
disc = struct('x', L1 / 2, 'm', rgb_mass('pinion', in, s.g.d1, s.b));
[x, top] = gbd.arch.layout.gearShaft(loads, 0, in.T_PT, in.n_PT, L1, disc, in);
if ~isempty(x)
    x.L = L1;
end
end

function [x, top] = idlerShaft(s1, s2, u1, g, in)
% An idler shaft: its gear (stage s1) at x_2 and its pinion (stage s2) at x_3 between two
% rollers of span b_1 + b_2 + idlerGap + span1_extra, the gear's forces in the two planes
% of its input mesh (1 the tangent, 2 the line of centres OQ), the forces of the output
% mesh on the pinion along QP, at the angle γ = π - α - β to QO, turned into these planes;
% at the torque of one path, T_design u_1/2, and the speed n_out/u_1; no axial force
% (spur); the gear and the pinion its discs. The idler at Q+ is the more heavily loaded
% of the two (its two loads meet at the smaller angle), and both take its shaft.
Lm = s1.b + s2.b + idlerGap() + in.span1_extra;
x2 = in.span1_extra / 2 + s1.b / 2;
x3 = Lm - in.span1_extra / 2 - s2.b / 2;
ga = pi - g.alpha - g.beta;
[Ft1, Fr1, Ft2, Fr2] = deal(s1.r.Ft, s1.r.Fr, s2.r.Ft, s2.r.Fr);
loads = struct('x', {x2, x3}, 'F1', {Ft1, Fr2 * sin(ga) - Ft2 * cos(ga)}, ...
    'F2', {Fr1, Fr2 * cos(ga) + Ft2 * sin(ga)}, 'C1', {0, 0}, 'C2', {0, 0});
discs = struct('x', {x2, x3}, 'm', {rgb_mass('gear2', in, s1.g.d2, s1.b), rgb_mass('pinion', in, s2.g.d1, s2.b)});
[x, top] = gbd.arch.layout.gearShaft(loads, 0, in.T_PT * u1 / 2, in.n_PT / u1, Lm, discs, in);
if ~isempty(x)
    x.L = Lm;
    x.x = [x2, x3];
end
end

function [x, top] = propellerShaft(s, g, in)
% The propeller shaft that carries the output gear of stage s (gbd.arch.layout.
% gearPropShaft): the resultant of its two meshes with the idler pinions at ±β from the
% line of centres, 2|cos β| times the forces of one in two planes; the two meshes add
% their axial forces (none on spur teeth); the gear its disc.
k = 2 * abs(cos(g.beta));
loads = struct('F1', k * s.r.Ft, 'F2', k * s.r.Fr, 'C1', 0, 'C2', 0);
[x, top] = gbd.arch.layout.gearPropShaft(loads, 2 * s.r.Fa, rgb_mass('gear2', in, s.g.d2, s.b), in);
end

function L = design(t1, t2, s1, s2, g, inp, mid, prop, LB, in, from2)
% A valid design of M3 from its tooth sets, its stages, its offset, its shafts, the lower
% bound of its candidate and the module list its second stage was sized from (from2,
% in.modules unless stepped up for offset_min_mm): the mass breakdown of the rough model (the gears, the
% input shaft L_1 + 60 and the two idler shafts L_mid + 60 long, each with two rollers and
% a QJ, then the tail of gbd.arch.layout.boxMass), the housing envelope and the key.
env = envelope(s1, s2, g);
own = [rgb_mass('shaft', in, inp.sh.d_o, inp.sh.d_i, inp.L + 60), ...
    2 * rgb_mass('shaft', in, mid.sh.d_o, mid.sh.d_i, mid.L + 60)];
mass = gbd.arch.layout.boxMass(gearParts(s1, s2, in), own, prop, env, in, [inp.sh.d_o, mid.sh.d_o, mid.sh.d_o]);
i = t1.i * t2.i;
t = struct('z1', t1.zp, 'z2', t1.zg, 'z3', t2.zp, 'z4', t2.zg, 'u1', t1.i, 'u2', t2.i, 'i', i, 'hunt', true);
key = struct('mass', mass.total, 'ratio', i, 'ratio_err', abs(i / in.i_target - 1), 'hunt', true, ...
    'v', [s1.r.v, s2.r.v], 'v_max', [vMax(), vMax()], 'offset', g.e);
L = struct('t', t, 's1', s1, 's2', s2, 'g', g, 'inp', inp, 'idler', mid, 'prop', prop, 'mass', mass, ...
    'env', env, 'key', key, 'bound', LB, 'modules2', from2);
end
