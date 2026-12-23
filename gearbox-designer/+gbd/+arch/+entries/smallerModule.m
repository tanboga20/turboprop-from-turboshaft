function b = smallerModule(t, s, Ts, ns, in, v_max, n_lo)
%SMALLERMODULE The next smaller module a sized planetary stage could take, and what fails there.
%   b = gbd.arch.entries.smallerModule(t, s, Ts, ns, in, v_max)
%   b = gbd.arch.entries.smallerModule(t, s, Ts, ns, in, v_max, n_lo)
%
%   t is the tooth-count set of the sized planetary stage s (the planet_stage output; of
%   t the fields zs, zp, zr, N and gap are read), Ts [N·m] and ns [rpm] the sun torque and
%   speed the stage is sized at, in the legacy-form inputs and v_max the limit of its
%   pitch line speed [m/s]; n_lo [rpm] is the lowest speed of the sun, ns by default, which
%   the sizing of a plain planet bearing reads (gbd.arch.stage.plainPlanetarySize). b is [] when no module of in.modules below s.m leaves the
%   smallest post gap, or for a module of a chosen design larger than the smallest that
%   passes (in.chosen: gbd.arch.stage.shown); otherwise the largest of them, sized at Ts and ns as legacy
%   size_stage2 sizes it (planet_stage, face width ceil(psi2 min(d_s, d_p))), as a struct:
%     m         its module [mm]
%     gears_ok  whether its gears pass, rated and static, in both meshes
%     gear      when they do not, the gear check furthest below its limit there, as the
%               stage entry names it (gbd.arch.select.reading of the S_H and S_F checks
%               of gbd.arch.entries.planetaryChecks); [] when they pass
%     bearing   the reading of its planet bearing, of L_10,mis, L_nm and s_0 the one nearest
%               its limit (gbd.arch.select.reading); of a plain planet bearing the check
%               that governs the diameter nearest to passing
%               (gbd.arch.stage.plainPlanetarySize), [] when the gears do not pass
%     F_c, F_gear   the centrifugal and the gear load of its planet bearing [N] (legacy
%               planet_bearing), by which the reading tells whether a wider face
%               lengthens the bearing's life or shortens it; not given for a plain one
%   When the gears pass there, the planet bearing sets the module of the stage.
%   gbd.arch.entries.planetaryStage reads the module of its stage by it, and
%   gbd.arch.m2.run the second stage at its own pair's load.

b = [];
if isfield(in, 'chosen') && in.chosen.least < s.m
    return                                  % a chosen module: a smaller one passes
end
smaller = in.modules(in.modules < s.m & in.modules * t.gap >= in.post_gap_min);
if isempty(smaller)
    return
end
m = smaller(end);
x = gbd.arch.stage.planetStage(t.zs, t.zp, t.zr, t.N, m, ceil(in.psi2 * min(t.zs * m, t.zp * m)), Ts, ns, in);
gear = [];
if ~x.gears_ok
    c = gbd.arch.entries.planetaryChecks(x, in, v_max);
    c = c(startsWith({c.quantity}, {'S_H', 'S_F'}));
    rows = [{c.quantity}; num2cell([c.value]); {c.op}; num2cell([c.limit]); repmat({'–'}, 1, numel(c))]';
    gear = gbd.arch.select.reading(rows);
end
if gbd.arch.stage.isPlain(in)
    if nargin < 7
        n_lo = ns;
    end
    in.modules = m;
    [~, why] = gbd.arch.stage.plainPlanetarySize(t, Ts, ns, in, n_lo);
    b = struct('m', m, 'gears_ok', x.gears_ok && ~isempty(why), 'gear', gear, 'bearing', []);
    if b.gears_ok
        b.bearing = why.reading;
    end
    return
end
rows = {
    'L_10,mis',  x.brg.L10_mission,  '>=', in.L10_req, 'h'
    's_0',       x.brg.s0,           '>=', in.s0_min,  '–'};
if isfield(in, 'roller')
    rows(end + 1, :) = {'L_nm', gbd.arch.stage.rollerLife(x, t, in).brg.L_nm, '>=', in.L10_req, 'h'};
end
b = struct('m', m, 'gears_ok', x.gears_ok, 'gear', gear, 'bearing', gbd.arch.select.reading(rows), 'F_c', x.brg.F_c, 'F_gear', x.brg.F_gear);
end
