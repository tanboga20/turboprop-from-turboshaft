function [i, first] = overspeed(G, f)
%OVERSPEED The turning parts at a speed above the rated one.
%   [i, first] = gbd.calc.special.overspeed(G, f) for the parts G of gbd.calc.special.readParts at
%   f times their speeds, at the take-off torque. i is the item list (gbd.calc.special.item):
%     rotors     Re over the hoop stress (gbd.calc.special.ringStress)
%     carriers   Re over the largest stress of plates, pins and posts, with the centrifugal force
%                of the planets
%     rollers    of the planets: C_0 over the static load with that force
%   first is where the first turning part yields: speed, as a multiple of the rated speed, and name.
%   It needs no limit of the engine.
%   How far the engine can overspeed is a number of its maker. 14 CFR 33.27 and CS-E 840 ask that
%   the rotors of fan, compressor and turbine do not burst at 120 % of their highest speed; they do
%   not name the gears of a reduction gearbox. CS-E 830 asks for 15 minutes at the overspeed to be
%   approved, for any rotating system of the engine.

i = gbd.calc.special.item();
first = struct('speed', Inf, 'name', {{'', ''}});
for q = G.rotors
    s = gbd.calc.special.ringStress(q.r_o, q.n);
    i(end + 1) = gbd.calc.special.item('overspeed', q.name, 'burst', q.Re / (s * f^2)); %#ok<AGROW>
    first = sooner(first, sqrt(q.Re / s), q.name);
end
for q = G.carriers
    S = @(f) safetyOf(q, f);
    i(end + 1) = gbd.calc.special.item('overspeed', q.name, 'yield', S(f)); %#ok<AGROW>
    [lo, hi] = deal(0, 1);
    if S(0) > 1
        while S(hi) > 1 && hi < 1e3
            [lo, hi] = deal(hi, 2 * hi);
        end
        for step = 1:40
            mid = (lo + hi) / 2;
            if S(mid) > 1
                lo = mid;
            else
                hi = mid;
            end
        end
    end
    first = sooner(first, lo, q.name);
end
for q = G.rollers
    if q.F_c > 0
        i(end + 1) = gbd.calc.special.item('overspeed', q.name, 'raceway', q.C0 / hypot(q.P_T + q.P_0, q.F_c * f^2)); %#ok<AGROW>
    end
end
end

function S = safetyOf(q, f)
r = gbd.calc.special.carrierStress(q, 1, f);
S = q.Re / max([r.pin, r.post, r.plate]);
end

function first = sooner(first, speed, name)
if speed < first.speed
    first = struct('speed', speed, 'name', {name});
end
end
