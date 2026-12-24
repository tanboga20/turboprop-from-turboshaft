function [V, hold] = planetaryVolumes(q, in, r)
%PLANETARYVOLUMES The volumes of the parts of planetary stages, as they are drawn [mm^3].
%   [V, hold] = gbd.arch.layout.planetaryVolumes(q, in, r): q has the fields ds, dp and dr (pitch
%   diameters), m, b, zs, zr, N, D_h (outer diameter of the ring), d_pin and D_or (pin and bore of
%   a planet), rollers (volume of the rollers of one planet, 0 with a plain bearing), Ft (force at
%   one mesh [N]), d_sun (bore of the sun), d_hub and L_hub (hub of the carrier), optional D_hub,
%   its outer diameter, arrays that expand against each other [mm]. in are the inputs of the calculation, r is
%   gbd.arch.layout.drawnRules.
%   V has the fields sun, planets (with their rollers), ring, carrier and pins (those of the
%   planets, always of steel). hold describes the ring for the housing: the diameters of its sleeve and of its lip,
%   the number n and the diameter d of the pins that hold it (gbd.cad.plan.ringHold).

[c, play] = deal(r.running_clearance, r.planet_side_clearance);
[m, b, N] = deal(q.m, q.b, q.N);
tc = gbd.arch.layout.plateOf(b, in, r);
V.sun = gbd.arch.layout.gearVolume(q.ds, m, b, q.d_sun, r);
V.planets = N .* (gbd.arch.layout.gearVolume(q.dp, m, b, q.D_or, r) + q.rollers);
% the ring and the pins that hold it
rim = (q.D_h - m .* (q.zr + 2.5)) / 2;
d = gbd.arch.layout.ringPin(rim, r);
p = r.p_ring;
if isfield(in, 'cast_sy')                                                % not A357 (gbd.mat.put)
    p = in.cast_sy / r.casting_factor / r.ring_pin_margin;
end
F = 1000 * in.K_over * q.Ft .* q.ds .* N / 1000 .* q.zr ./ q.zs ./ q.D_h;
n = max(r.ring_pins_min, ceil(F ./ (b .* d / 2 * p) - 1e-9));
V.ring = (pi / 4 * q.D_h.^2 - gbd.arch.layout.toothedArea(q.dr, m, -1) - n * pi / 8 .* d.^2) .* b;
hold = struct('sleeve', q.D_h + d + 2 * r.housing_wall, 'lip', q.D_h - rim, 'n', n, 'd', d);
% the carrier: two full plates, the hub, the posts between the planets and the pins
a = (q.ds + q.dp) / 2;
D = q.ds + 2 * q.dp;
room = 2 * a - q.d_pin - 2 * (r.shaft_edge_chamfer + r.shoulder_fillet);
if isfield(q, 'D_hub')                                                  % over a spline (gbd.arch.layout.hubOf)
    D_hub = q.D_hub;
else
    D_hub = r.hub_ratio * q.d_hub;                                      % as large as the pins leave it
    narrow = D_hub > room & floor(room + 1e-9) >= r.hub_least * q.d_hub;
    D_hub = D_hub + narrow .* (floor(room + 1e-9) - D_hub);
end
plates = 2 * D.^2 - (q.ds + 2 * m + 2 * c).^2 - q.d_hub.^2 - 2 * N .* q.d_pin.^2;
v = 2 * a .* sin(pi ./ N) - (q.dp + 2 * m) - 2 * c;                     % width and thickness of a post
h = 2 * min(a - (q.ds / 2 + m) - c, (q.dr / 2 - m) - a - c);
[ro, ri] = deal(a + h / 2, a - h / 2);
there = v >= 5 & h >= 5;
v = min(max(v, 0) / 2, sqrt(max(ro.^2 - ri.^2, 0)));
post = v .* sqrt(ro.^2 - v.^2) + ro.^2 .* asin(v ./ ro) - 2 * v .* ri;
pin = pi / 4 * q.d_pin.^2 * (1 - r.pin_bore_ratio^2) .* (b + 2 * (play + tc));
V.carrier = pi / 4 * (plates .* tc + (D_hub.^2 - q.d_hub.^2) .* q.L_hub) ...
    + there .* (N .* (b + 2 * play) .* post);
V.pins = N .* pin;
end
