function r = meshSweep(stage)
%MESHSWEEP Interference of the teeth of a planetary stage over one mesh period.
%   r = gbd.calc.planetary.meshSweep(stage) turns the nominal, backlash-free teeth of a
%   stage through one mesh period (one tooth pitch of the sun) in 48 steps, in the frame
%   of the carrier, and measures the area in which two gears overlap in the transverse
%   plane. stage has the fields
%     zs, zp, zr, N   teeth of the sun, a planet and the ring, number of planets     [-]
%     m, alpha_n      module and pressure angle (spur teeth)                   [mm], [deg]
%     x               profile shifts [sun, planet, ring], the ring's with the sign of
%                     gbd.calc.gearpair.geometry; zero when empty or missing         [-]
%     dar             tip diameter of the ring; when empty or missing the full addendum
%                     shortened just clear of the planet's root fillet, as on the page of
%                     the calculator                                                [mm]
%   r has the fields
%     ok         true when no overlap exceeds tol_mm2
%     area_mm2   the largest overlap of one pair of gears [mm²]
%     angle_deg  the angle of the sun to the carrier at that step, from a sun tooth on the
%                line of centres of the first planet, 0 to 360/zs [deg]
%     pair       where it is: 'sun-planet', 'planet-ring' or 'planet-planet'; '' when ok
%     tol_mm2    the overlap the polygons of two correct touching flanks can show [mm²]
%
%   Teeth: involute flanks; the root of the sun and the planets is the fillet the basic
%   rack of ISO 53:1998, profile A (h_aP 1, h_fP 1.25, rho_fP 0.38) generates, undercut
%   included; the ring's flank runs into its root circle by an arc of rho_fP m (assumption
%   of the app: the fillet a pinion cutter leaves depends on the cutter, not known here).
%   A rack corner that does not fit at a large pressure angle takes the largest radius that
%   does. The centre distance is that of the sun-planet pair; without one (shifts whose
%   involute is not above zero) ok is false and the numbers are NaN. A ring tip inside the
%   base circle goes on radially from the base circle.
%
%   Phases: evenly spaced planets, each with a space centred on the sun's tooth at the
%   same point of the mesh; the first planet has a tooth centred in the ring's space. The
%   planet k then meets the ring k (z_s + z_r)/N pitches on, a whole number when the
%   stage can be assembled; otherwise the rest is a true overlap with the ring.
%
%   Tolerance: a flank is a polygon through points of the involute, so a chord of length L
%   departs from it by L²/(8 rho), and two flanks in contact overlap by at most the sum of
%   their departures over one chord. tol_mm2 is that area at the longest chord for every
%   flank that can be in contact at once.

STEPS = 48;
z = [stage.zs, stage.zp, stage.zr];
N = stage.N;
m = stage.m;
alpha = deg2rad(stage.alpha_n);
x = [0, 0, 0];
if isfield(stage, 'x') && ~isempty(stage.x)
    x = stage.x;
end
pair = struct('z1', z(1), 'z2', z(2), 'mn', m, 'alpha_n', stage.alpha_n, 'beta', 0, 'b', m, ...
    'x1', x(1), 'x2', x(2), 'internal', false, 'haP', 1, 'hfP', 1.25, 'rhofP', 0.38, 'aw', [], ...
    'da1', [], 'da2', []);
G = gbd.calc.gearpair.geometry(pair);
a = G.aw;
r = struct('ok', false, 'area_mm2', NaN, 'angle_deg', NaN, 'pair', '', 'tol_mm2', NaN);
if ~isfinite(a)
    return
end
if isfield(stage, 'dar') && ~isempty(stage.dar)
    rar = stage.dar / 2;
else
    [pair.z1, pair.z2, pair.x1, pair.x2, pair.internal, pair.aw] = deal(z(2), z(3), x(2), x(3), true, a);
    Gpr = gbd.calc.gearpair.geometry(pair);
    [~, ~, made] = ringClearTip(Gpr, m);
    rar = max(Gpr.da2, ceil(made * 100 - 1e-6) / 100) / 2;
end
[sun, eS] = externalTooth(z(1), m, x(1), alpha);
[planet, eP] = externalTooth(z(2), m, x(2), alpha);
[ring, eR] = ringSpace(z(3), m, x(3), alpha, rar);
ras = G.da1 / 2;
rap = G.da2 / 2;

% the overlap of each kind of pair at every step; u is the turn of the sun in pitches
u = (0:STEPS - 1) / STEPS;
area = zeros(3, STEPS);
% sun and planet: the same for every planet but for its place in the period
h = reach(a, ras, rap);
A = sector(sun, z(1), h(1), 1);
B = -sector(planet, z(2), h(2), 1);                % the planet's teeth towards the sun
for j = 1:STEPS
    area(1, j) = overlap(turned(A, u(j), z(1)), a + turned(B, 0.5 - u(j), z(2)));
end
% planet and ring, the ring as its material around the spaces; the planet furthest from
% the pitch of the ring
k = (0:N - 1) * (z(1) + z(3)) / N;
off = k - round(k);
[~, at] = max(round(abs(off), 9));
h = reach(a, rar, rap);
A = sector(planet, z(2), pi - h(2), 1);
B = sector(ring, z(3), h(1), -1);
for j = 1:STEPS
    area(2, j) = overlap(a + turned(A, -u(j), z(2)), turned(B, off(at) - u(j), z(3)));
end
% two neighbouring planets, only where their tip circles cross; the second planet's teeth
% follow from the sun's at its place
c = 2 * a * sin(pi / N);
if N > 1 && c < 2 * rap
    h = reach(c, rap, rap);
    % a coarser outline: planets in collision overlap far more than its chords depart
    A = sector(planet(unique([1:5:end, end])), z(2), h(1), 1);
    % the directions of the line of centres seen from each planet, about its own direction
    % from the sun: pi/2 + pi/N on the first, -(pi/2 + pi/N) on the second
    turn = (pi / 2 + pi / N) * z(2) / (2 * pi);
    p1 = 0.5 + z(2) / 2;                            % the first planet: its tooth position
    for j = 1:STEPS
        first = p1 - u(j);
        second = first + z(1) / N;                  % the sun has z_s/N pitches to go
        area(3, j) = overlap(turned(A, first - turn, z(2)), ...
            c - turned(A, second + turn, z(2)));
    end
end

L = max([eS(1), eP(1), eR(1)]);
s = sort([eS(2), eP(2), eR(2)], 'descend');
% the two sides of the at most three teeth in mesh at once
r.tol_mm2 = 2 * 3 * L * (s(1) + s(2));
[r.area_mm2, at] = max(area(:));
[row, col] = ind2sub(size(area), at);
r.angle_deg = u(col) * 360 / z(1);
r.ok = r.area_mm2 <= r.tol_mm2;
if ~r.ok
    names = {'sun-planet', 'planet-ring', 'planet-planet'};
    r.pair = names{row};
end
end

% ---------------------------------------------------------------- outlines

function [t, e] = externalTooth(z, m, x, alpha)
% One tooth of an external gear as complex points about the gear's centre, its middle on
% the real axis, from the middle of one space to the middle of the next (angles rising);
% e = [longest chord, largest departure from the involute] of its flanks [mm].
r = z * m / 2;
rb = r * cos(alpha);
ra = r + m * (1 + x);
% the radius of the rack's corner: 0.38, at most the full radius of the rack's tip
c = min(0.38, (pi / 4 - 1.25 * tan(alpha)) / (1 / cos(alpha) - tan(alpha)));
rho = c * m;
h = m * (1.25 - c - x);                             % rack corner centre below the pitch line
w = m * (pi / 4 - (1.25 - c) * tan(alpha)) - rho / cos(alpha);       % and off its middle
% the fillet: the envelope of the rack's corner, psi the angle of the common normal
% (through the pitch point) with the pitch line, from the root circle to the flank
psi = linspace(pi / 2, alpha, 400);
q = h ./ sin(psi) + rho;
rf = hypot(q .* cos(psi), r - q .* sin(psi));
hf = pi / z - atan2(q .* cos(psi), r - q .* sin(psi)) + (h ./ tan(psi) - w) / r;
half = @(r) (pi / 2 + 2 * x * tan(alpha)) / z + tan(alpha) - alpha - inv(acos(min(rb ./ r, 1)));
if half(ra) < 0
    ra = fzero(half, [rb, ra]);                     % a pointed tooth ends at its point
end
last = numel(psi);
if x < 1.25 - c * (1 - sin(alpha)) - z * sin(alpha)^2 / 2
    % undercut: the fillet ends where it crosses the involute
    last = find(rf >= rb & hf >= half(rf), 1);
    if isempty(last)
        last = numel(psi);
    else
        % the crossing itself, between the last two points
        d = hf(last - 1:last) - half(max(rf(last - 1:last), rb));
        part = min(max(-d(1) / (d(2) - d(1)), 0), 1);
        rf(last) = rf(last - 1) + part * (rf(last) - rf(last - 1));
        hf(last) = half(max(rf(last), rb));
    end
end
[flank, e] = involute(rb, max(rf(last), rb), ra, half);
keep = unique(round(linspace(1, last, 40)));
side = [rf(keep) .* exp(1i * hf(keep)), flank(2:end)];
tip = ra * exp(1i * linspace(1, 0, 4) * max(half(ra), 0));
root = rf(1) * exp(1i * linspace(pi / z, hf(1), 3));
side = [root(1:end - 1), side, tip(2:end)];
t = [conj(side), fliplr(side(1:end - 1))];
end

function [t, e] = ringSpace(z, m, x, alpha, ra)
% One tooth space of the ring as complex points, its middle on the real axis, from the
% middle of one tooth to the middle of the next (angles rising); e as externalTooth.
r = z * m / 2;
rb = r * cos(alpha);
rf = r + m * (1.25 + x);
half = @(r) (pi / 2 + 2 * x * tan(alpha)) / z + tan(alpha) - alpha - inv(acos(min(rb ./ r, 1)));
% the arc tangent to the flank and to the root circle: with w = sqrt(r² - rb²) at the end
% of the flank, its centre is at sqrt(rb² + (w - rho)²) = rf - rho
rho = 0.38 * m;
for k = 1:20
    w = rho + sqrt(max((rf - rho)^2 - rb^2, 0));
    rE = hypot(w, rb);
    end1 = rE * exp(1i * half(rE));
    normal = exp(1i * (half(rE) - acos(rb / rE) - pi / 2));
    c = end1 + rho * normal;
    if angle(c) >= 0
        break
    end
    rho = 0.8 * rho;                                % a narrow space: a smaller arc
end
[flank, e] = involute(rb, max(ra, rb), rE, half);
turn = angle(c / -normal);
fillet = c - rho * normal * exp(1i * linspace(0, turn, 8));
tip = ra * exp(1i * linspace(pi / z, half(max(ra, rb)), 4));
root = rf * exp(1i * linspace(angle(c), 0, 3));
side = [tip, flank(1 + (ra >= rb):end), fillet(2:end), root(2:end)];
t = [conj(side), fliplr(side(1:end - 1))];
end

function [p, e] = involute(rb, r1, r2, half)
% The flank between the radii r1 and r2 at even steps of the roll angle; its longest chord
% and largest departure (chord²/8 over the radius of curvature rb t).
t = linspace(sqrt((r1 / rb)^2 - 1), sqrt((r2 / rb)^2 - 1), 40);
r = rb * hypot(1, t);
p = r .* exp(1i * half(r));
rho = rb * t(end);
L = rho * (t(end) - t(1)) / 39;
e = [L, rb * t(end) * (t(end) - t(1))^2 / 39^2 / 8];
end

function v = inv(a)
v = tan(a) - a;
end

% ---------------------------------------------------------------- pairs

function h = reach(a, r1, r2)
% The angles, about each of two centres a apart, from the line towards the other centre to
% the crossing of the circles r1 and r2; 0 where they do not cross.
h = real([acos((a^2 + r1^2 - r2^2) / (2 * a * r1)), acos((a^2 + r2^2 - r1^2) / (2 * a * r2))]);
end

function p = sector(t, z, h, sense)
% The teeth (of the ring: the spaces) of outline t that can lie within the angle h of the
% real axis, closed inwards for a gear (sense 1) and outwards for the ring (sense -1).
n = min(ceil(h * z / (2 * pi)) + 1, floor((z - 1) / 2));
p = reshape(t(1:end - 1).' * exp(2i * pi * (-n:n) / z), 1, []);
p(end + 1) = t(end) * exp(2i * pi * n / z);
if sense > 0
    back = 0.8 * min(abs(t));
else
    back = 1.05 * max(abs(t));
end
p = [p, back * exp(1i * linspace(angle(p(end) * exp(-1i * pi * n / z)) + pi * n / z, ...
    angle(p(1) * exp(1i * pi * n / z)) - pi * n / z, 8 * n + 2))];
end

function p = turned(p, u, z)
% The sector p turned by the part of u pitches that is left over whole ones.
p = p * exp(2i * pi * (u - round(u)) / z);
end

function s = overlap(p, q)
% The common area of the polygons p and q.
A = polyshape(real(p), imag(p), 'Simplify', false, 'KeepCollinearPoints', true);
B = polyshape(real(q), imag(q), 'Simplify', false, 'KeepCollinearPoints', true);
s = area(intersect(A, B));
end
