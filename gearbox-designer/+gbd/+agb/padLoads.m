function p = padLoads(a, d)
%PADLOADS The studs and the seal of the pad of an accessory.
%   p = gbd.agb.padLoads(a, d) for an accessory a of gbd.agb.duties and the diameter d of its
%   shaft at the seal [mm]. The struct p has the fields
%     M        overhung moment at 1 g [N·m] (gbd.agb.duties)
%     F_1g     force in the most loaded stud at 1 g [N]: 2 M/(n R), n studs on a circle of
%              radius R, tilted about the centre of the pad
%     F        the largest stud force of the crash loads [N]: M at g_vertical, M at g_side, or
%              the mass pulled straight off at g_vertical shared by all studs. The mass is
%              left out while it is not known
%     A        tensile stress area of a stud [mm²]: pi/4 (D - 0.9743/n)^2 of a UN thread, D
%              [in] and n threads an inch (The Engineering ToolBox, Bolts: threads and stress
%              area, eq. (1), https://www.engineeringtoolbox.com/bolt-threads-stress-d_856.html).
%              The studs have UNJ threads, whose root is larger: the area is on the safe side
%     S        yield safety of the stud, and S_min, the least one asked for (rules stud_yield
%              and stud_safety)
%     v_seal   speed of the shaft at the seal [m/s], v_max the limit of a lip seal (seal_speed);
%              faster shafts get another kind of seal (gbd.agb.seals)
%     ok       1x2 logical: studs, seal; a value that is NaN was not evaluated, ok is then false
%   A pad without a known stud circle, or an accessory without a moment, gives NaN.
%   Loads: NASA CR-135192, p. 188.

r = gbd.agb.rules();
p = struct('M', a.M_over, 'F_1g', NaN, 'F', NaN, 'A', NaN, 'S', NaN, 'S_min', r.stud_safety, ...
    'v_seal', pi * d * a.n / 60000, 'v_max', r.seal_speed, 'ok', [false false]);
p.ok(2) = p.v_seal <= p.v_max;
q = a.pad;
if isempty(q) || isnan(q.studs) || isnan(q.bolt_circle_mm) || isempty(q.stud)
    return
end
p.F_1g = 2 * p.M * 1000 / (q.studs * q.bolt_circle_mm / 2);
pull = 0;
if ~isnan(a.m)
    pull = a.m * 9.80665 * r.g_vertical / q.studs;
end
p.F = max(p.F_1g * max(r.g_vertical, r.g_side), pull);
if isnan(p.F_1g)
    p.F = NaN;                              % the moment decides, and it is not known
end
s = regexp(q.stud, '^(\d*\.\d+)-(\d+)', 'tokens', 'once');
if ~isempty(s)
    p.A = pi / 4 * (str2double(s{1}) - 0.9743 / str2double(s{2}))^2 * 25.4^2;
    p.S = r.stud_yield * p.A / p.F;
    p.ok(1) = p.S >= p.S_min;
end
end
