function X = crossings(M, K, body, E, range)
%CROSSINGS How far each mode of a gear body stays from the frequencies of its meshes.
%   X = gbd.calc.gearbody.crossings(M, K, body, E, range)
%
%   M, K: gbd.calc.gearbody.modes. body, E: gbd.calc.gearbody.compute. range: the lowest and the highest steady speed as shares
%   of the rated speed. E: one element per mesh, with the fields
%     z       teeth of this gear
%     n       speed of the gear against the place of the mesh [rpm] at rated speed. For a sun or a
%             planet that is its speed against the carrier, for a fixed ring the speed of the carrier
%     spin    its own speed [rpm], positive when it turns the same way as n
%     N       number of planets that mesh with it, all around and evenly spaced, 1 for one mesh
%     second  the push twice per tooth as a share of that once per tooth (gbd.calc.gearbody.compute)
%     and what gbd.calc.gearbody.response needs
%
%   X has a row per mode, mesh, order k (1: mesh frequency, 2: twice that) and direction, sorted by
%   distance, with the fields
%     mode    row of M;  mesh: element of E;  k;  way (1: wave with the turning, -1: against it, 0: D = 0)
%     f_mode, f_force   the two frequencies in the frame of the gear at the nearest speed [Hz]
%     away    the distance [%] of the force from the mode; 0 when they meet inside the range
%     at      the speed at which they meet, as a share of the rated speed (also outside the range)
%     safety  safety against fatigue [-] if they meet, sa the changing stress then [MPa]. This is the
%             worst case (gbd.calc.gearbody.response): the damping of a gear that hangs free, and a push
%             twice per tooth as strong as that once per tooth
%     best    the same safety in the most likely case. Damping 0.02: with it NASA's calculation of the
%             running planetary stage of the UH-60A met the measured stresses of the ring (NASA TP-2789,
%             figure 16). It is that of the mesh; no published value was found for the body of a running
%             gear. The push twice per tooth has the share E.second of that once per tooth
%     now     the same safety at the nearest speed of the range
%             (gbd.calc.gearbody.response; the push of evenly spaced planets cancels for most waves)
%
%   The force stands still while the gear turns. The gear feels it at (k z + D) n for a wave against the
%   turning and at (k z - D) n for a wave with it (Drago, Gear Technology, January/February 1992,
%   equation 3).

X = struct('mode', {}, 'mesh', {}, 'k', {}, 'way', {}, 'order', {}, 'f_mode', {}, 'f_force', {}, 'away', {}, 'at', {}, 'safety', {}, 'sa', {}, 'best', {}, 'now', {});
for i = 1:numel(M)
    ways = [1 -1];
    if M(i).D == 0
        ways = 0;
    end
    for j = 1:numel(E)
        for k = 1:2
            for way = ways
                order = k * E(j).z - way * M(i).D;
                turned = way * sign(order);           % more waves than teeth: the push runs the other way
                order = abs(order);
                if order == 0
                    continue
                end
                force = @(s) order * E(j).n / 60 * s;
                mode = @(s) gbd.calc.gearbody.waveAt(M(i), E(j).spin / 60 * s, sign(turned + 0.5) * (turned ~= 0));
                gap = mode(range) ./ force(range) - 1;
                x = struct('mode', i, 'mesh', j, 'k', k, 'way', turned, 'order', order, 'f_mode', NaN, 'f_force', NaN, 'away', 0, ...
                    'at', meet(mode, force), 'safety', NaN, 'sa', NaN, 'best', NaN, 'now', NaN);
                s = x.at;
                if gap(1) * gap(2) > 0
                    [~, q] = min(abs(gap));
                    [x.away, s] = deal(100 * abs(gap(q)), range(q));
                end
                [x.f_mode, x.f_force] = deal(mode(s), force(s));
                spin = E(j).spin * s;
                m = M(i);
                m.f = x.f_mode;                       % as it is at this speed
                [x.safety, x.sa] = gbd.calc.gearbody.response(m, K, body, E(j), order, spin, 1);
                share = [1, E(j).second];
                x.best = gbd.calc.gearbody.response(m, K, body, E(j), order, spin, 1, share(k), 0.02);
                x.now = x.safety;
                if x.away > 0
                    x.now = gbd.calc.gearbody.response(m, K, body, E(j), order, spin, x.f_force / x.f_mode);
                end
                X(end + 1) = x; %#ok<AGROW>
            end
        end
    end
end
[~, k] = sort([X.away]);
X = X(k);
end

function s = meet(mode, force)
% The speed at which the force meets the mode; the mode moves little with the speed.
s = 1;
for i = 1:30
    s = s * mode(s) / force(s);
    if ~(s < 50)
        s = Inf;
        return
    end
end
end
