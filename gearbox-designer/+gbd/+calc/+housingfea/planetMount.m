function m = planetMount(kind, t, s, in, plate)
%PLANETMOUNT How a planet sits on its carrier: how stiff, how long its bearing lives, how heavy.
%   m = gbd.calc.housingfea.planetMount(kind, t, s, in, plate): kind one of
%     'straddle'    the pin of the design held in both plates of the carrier, with cylindrical
%                   rollers that run in the planet
%     'spherical'   the same with a double-row spherical roller bearing: the planet is its
%                   outer ring and can tilt on it
%     'flexpin'     a slender pin held in one plate only; a sleeve stands on its free end and
%                   carries the rollers. The load bends the pin to an S, and the sleeve stays
%                   upright (gbd.calc.housingfea.flexPin, which also takes plate)
%   t is the tooth set of a planetary stage of the design (N, the planets), s the stage with its
%   cylindrical rollers (planet_stage), in the inputs of the run (res.R.in). Lengths in mm, forces in N, masses in kg.
%
%   Fields of m:
%     kind, ok     whether bearing and pin keep every limit; why, the ids of the ones not kept:
%                  'life', 'static', 'speed', 'width', 'room', and of the flexible pin 'core',
%                  'sleeve', 'seat', 'plate', 'weld'
%     k            [N m/rad] against tilting in the plane of the load on the pin and across it
%     M            [N m] the friction against tilting at the rated torque
%     alpha        the pressure angle [deg]
%     d_pin, D_rw  the diameter of the pin (of a flexible pin its slender part) and of the
%                  raceway in the planet; B the width of the bearing; designation ('' for
%                  rollers made for the design)
%     C, C0, P, P_max   load ratings, the load at the rated and at the limit torque
%     L10, s0, n, n_lim, p_max   life over the mission [h], static safety, speed on the pin with
%                  the overspeed [rpm] and the highest one of the catalogue (NaN: none given),
%                  largest contact pressure at the rated torque [MPa]
%     sigma, sigma_lim   bending stress of the flexible pin at the limit torque and what is
%                  allowed [MPa]; NaN for the others
%     angle        the tilt between planet and carrier the pin bears once a turn [rad]: at the rated and at
%                  the limit load; Inf for the others
%     flex         the flexible pin with its checks (gbd.calc.housingfea.flexPin); [] for the others
%     dmass        what all planets of the stage weigh more than with 'straddle', without the
%                  carrier
%
%   Rollers. A roller holds with K δ^(10/9), K = 0.3555 E/(1 - ν²) L^(8/9) for one raceway and
%   2^(-10/9) times it for two (NASA/TM-2012-217115, (20a)). Without play the load sinks the pin by δ,
%   and the loaded rollers tilt it back with their stiffness times L²/12.
%   Spherical roller bearings are those of data/bearings_spherical.csv. The planet takes the
%   place of the outer ring; its raceway is 0.90 times as large as the outer diameter in the
%   catalogue (SKF 22308 E: shoulder 74.3 mm, width 33 mm, outer diameter 90 mm). The steel
%   below the teeth stays as thick as with rollers. The lightest bearing that lives long enough
%   is taken, else the one that lives longest. Friction: the rollers slide along the axis with
%   the coefficient 0.05 of a full oil film (SKF, frictional moment, mineral oil) at the
%   raceway; with the load in one plane this makes 0.05 P D/2. The film lets a turning bearing
%   tilt with far less, so this is an upper bound.
%   The centrifugal force of the planet acts across the load of the teeth, as in the design.
%   Contact pressure: C_0 is the load of 4000 MPa (ISO 76), and the pressure of a line contact
%   grows with the root of the load.

if nargin < 5
    plate = [];
end
E = 206000;
g = s.brg;
N = t.N;
m = struct('kind', kind, 'ok', true, 'why', {{}}, 'k', [Inf Inf], 'M', 0, 'alpha', in.alpha_n, 'd_pin', g.d_pin, ...
    'D_rw', g.D_or, 'B', g.L_w, 'designation', '', 'C', g.C, 'C0', g.C0, 'P', g.P100, ...
    'P_max', hypot(g.F_gear * in.K_over, g.F_c * in.overspeed^2), 'L10', g.L10_mission, 's0', g.s0, ...
    'n', s.n_p_rel * in.overspeed, 'n_lim', NaN, 'p_max', 4000 * sqrt(g.P100 / g.C0), 'sigma', NaN, 'sigma_lim', NaN, ...
    'angle', Inf, 'flex', [], 'dmass', 0);

% ---- cylindrical rollers between pin and planet
K = 0.3555 * E / (1 - 0.3^2) * g.L_w^(8 / 9) / 2^(10 / 9);
c = cosd((0:g.Z - 1) * 360 / g.Z);
c = c(c > 1e-9);
d = (g.P100 / (K * sum(c.^(19 / 9))))^(9 / 10);
k = 10 / 9 * K * (d * c).^(1 / 9) * g.L_w^2 / 12;
rollers = [sum(k .* c.^2), sum(k .* (1 - c.^2))] / 1000;       % N m/rad

switch kind
    case 'straddle'
        L = s.b + 2 * gbd.cad.rule('planet_side_clearance') + gbd.cad.plan.carrierPlate(s);
        I = pi / 64 * g.d_pin^4 * (1 - gbd.cad.rule('pin_bore_ratio')^4);
        pin = 12 * E * I / L / 1000;
        m.k = 1 ./ (1 ./ rollers + 1 / pin);
        if ~s.bearing_ok
            m = fail(m, in);
        end
    case 'flexpin'
        p = gbd.calc.housingfea.flexPin(t, s, in, plate);
        [m.flex, m.d_pin, m.angle, m.ok, m.why] = deal(p, p.d, p.angle, p.ok, p.why);
        [m.sigma, m.sigma_lim] = deal(p.checks(1).value, p.checks(1).limit);
        m.k = 1 ./ (1 ./ rollers + 1 / p.k);
        rho = in.rho_steel;
        m.dmass = N * rho * (gbd.cad.part.flexPin('planet_pin', p).volume_mm3 - pi / 4 * (1 - gbd.cad.rule('pin_bore_ratio')^2) * g.d_pin^2 ...
            * (s.b + 2 * gbd.cad.rule('planet_side_clearance') + 2 * gbd.cad.plan.carrierPlate(s)));
        if ~s.bearing_ok
            m = fail(m, in);
        end
    case 'spherical'
        m = sphericalOf(m, N, s, in);
    otherwise
        error('gbd:housingfea:mount', 'No planet mount %s.', kind);
end
end

function m = fail(m, in)
% The limits of the bearing that are not kept.
m.ok = false;
tests = {'life', m.L10 < in.L10_req; 'static', m.s0 < in.s0_min; 'speed', m.n > m.n_lim};
m.why = [m.why, tests([tests{:, 2}], 1).'];
end

function best = sphericalOf(m, N, s, in)
% The bearing for the planets of the stage s from the catalogue.
g = s.brg;
best = [];
rho = in.rho_steel * pi / 4;
for b = reshape(catalogue(), 1, [])
    D = 0.90 * b.D;                                  % the raceway in the planet
    if D > g.D_or || b.d >= D
        continue
    end
    q = m;
    ring = rho * (b.D^2 - D^2) * b.B;                % the outer ring the planet replaces
    own = max(b.mass - ring, 0.3 * b.mass);
    gear = rho * (s.dp^2 - D^2) * s.b;
    [q.designation, q.d_pin, q.D_rw, q.B, q.C, q.C0, q.n_lim] = deal(b.designation, b.d, D, b.B, b.C, b.C0, b.n_lim);
    w = s.n_c * 2 * pi / 60;
    Fc = (gear + own) * (s.ds + s.dp) / 2000 * w^2;
    q.P = hypot(g.F_gear, Fc);
    q.P_max = hypot(g.F_gear * in.K_over, Fc * in.overspeed^2);
    q.L10 = 1 / sum(in.mission(:, 1) .* (hypot(g.F_gear * in.mission(:, 2), Fc) / b.C).^(10 / 3)) * 1e6 / (60 * s.n_p_rel);
    q.s0 = b.C0 / q.P_max;
    q.p_max = 4000 * sqrt(q.P / b.C0);
    q.M = 0.05 * q.P * D / 2 / 1000;
    q.k = [0 0];
    q.width = b.B;
    pins = rho * (1 - gbd.cad.rule('pin_bore_ratio')^2) * (b.d^2 - g.d_pin^2) ...
        * (s.b + 2 * gbd.cad.plan.carrierPlate(s));
    q.dmass = N * (gear + own + pins - s.m_planet);
    q = fail(q, in);
    if b.B > s.b + 2 * gbd.cad.rule('planet_side_clearance')
        q.why{end + 1} = 'width';
    end
    q.ok = isempty(q.why);
    if isempty(best) || q.ok && (~best.ok || q.dmass < best.dmass) ...
            || ~q.ok && ~best.ok && score(q, in) > score(best, in)
        best = q;
    end
end
if isempty(best)
    best = m;
    best.ok = false;
    best.why = {'room'};
    [best.k, best.M] = deal([0 0], 0.05 * m.P * m.D_rw / 2000);
else
    best = rmfield(best, 'width');
end
end

function x = score(q, in)
% How near a bearing comes to what is asked of it, the worst of its shares.
x = min([q.L10 / in.L10_req, q.s0 / in.s0_min, q.n_lim / q.n]) - 10 * any(strcmp(q.why, 'width'));
end

function T = catalogue()
% The rows of data/bearings_spherical.csv, read once.
persistent kept
if isempty(kept)
    file = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), 'data', 'bearings_spherical.csv');
    kept = table2struct(gbd.lib.readLibrary(file, {'d', 'D', 'B', 'C', 'C0', 'e', 'Y1', 'Y2', 'Y0', 'n_ref', 'n_lim', 'mass', 'page'}));
end
T = kept;
end
