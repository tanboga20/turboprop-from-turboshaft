function P = propeller(res, A)
%PROPELLER The propeller shaft of a design on its bearings, with the propeller, for the package of ANSYS.
%   P = gbd.ansys.propeller(res, A): res the gbd.run result, A its housing (gbd.ansys.model). ANSYS joins this shaft to
%   the housing and finds the forces of its bearings by itself.
%   Lengths in mm, forces in N, moments in N mm, stresses in MPa, masses in t (1000 kg), in the frame of the CAD plan.
%   P has the fields
%     E, nu, rho  the steel of the shaft
%     steps       Kx4: from z, to z, outer diameter, bore: the turned profile of the drawing without its fillets
%     points      the places on the shaft, struct array: id ('drive', 'propeller', 'bearing', 'thrust'), z, seat, its
%                 number in A.seats (NaN for the first two)
%     masses      Mx4: z, mass, moment of inertia about a diameter and about the axis [t mm²]; the propeller is last
%     springs     struct array, one for each bearing: seat, role, K and power, the law of the bearing F = K δ^power, with
%                 count, d_w, l_w, C0 and name, of which it is made; for the four-point bearing along the axis
%     teeth       struct array, the gears whose teeth press on the shaft: x, y, z [mm], T [N m], d, Ft, Fr, Fa and
%                 F = [Fx Fy Fz]; none where a planet carrier turns the shaft
%     sets        1x3 struct array, the limit load, the same with the moment of the propeller turned round, and the rated
%                 load: label_tr, label_en, housing (its number in A.sets), over and nz, the factors on the torque and on
%                 the weight, thrust, torque and moment at the propeller, on the shaft, F, 3xN, the loads of the housing
%                 beside the forces of this shaft (below), and app, what the app has beside it: force 3xB on the housing at
%                 each bearing and slope 1xB [rad], NaN where it has none
%     turn        1 when the shaft turns about +z, -1 when about -z: the input shaft turns about -z
%     n, n_max    speed of the propeller, its highest continuous one [rpm], blades (NaN: not known)
%     app         the critical speeds of the app [rpm] on its bearings, the housing stiff: n_fwd, n_bwd
%     g           [mm/s²]
%     tilt        how stiff the engine mount holds the flange against a tilt [N mm/rad]: [] for one that does not move, the page
%                 puts another value here
%   P = [] when the design has no mass or moment of inertia for its propeller, or no propeller shaft with two roller bearings.
%
%   The forces of this shaft on its bearings are the result of ANSYS, which spreads each evenly round its seat. A roller bearing
%   presses on the loaded half of its seat. So F holds the bearings of the other shafts and, for the roller bearings of this
%   one, the difference between the pressure of gbd.ansys.model and an even one. These forces are in balance on every seat: they
%   change no force of a bearing, only the place where the seat is pressed.

P = [];
D = gbd.arch.parts(res);
in = res.R.in;
W = gbd.calc.shaft.propWhirl(res);
own = find(strcmp({A.seats.part}, 'prop') & ismember({A.seats.role}, {'roller', 'qj'}));
if W.missing || sum(strcmp({A.seats(own).role}, 'roller')) ~= 2
    return
end
[~, order] = sort([A.seats(own).z]);
own = own(order);
Q = gbd.calc.shared.designPlan(res);
H = gbd.calc.housingfea.designHousing(res, false, false, Q);
steel = gbd.mat.rho(in, 'shaft') * 1e-3;                                         % t/mm³
P = struct('E', in.shaft_E, 'nu', 0.3, 'rho', steel);
P.steps = stepsOf(Q.parts(strcmp({Q.parts.id}, 'prop_shaft')));

% ---- the places on the shaft and the masses it carries
rollers = own(strcmp({A.seats(own).role}, 'roller'));
z_prop = A.seats(rollers(2)).z + in.prop_overhang;
m = H.masses(strcmp({H.masses.part}, 'prop'));
gear = m(1:end - 2);                                                             % the last two: the shaft, the propeller
z_drive = P.steps(1, 1);
if ~isempty(gear)
    z_drive = max(z_drive, gear(1).z);
end
P.points = struct('id', [{'drive', 'propeller'}, repmat({'bearing'}, 1, numel(own))], ...
    'z', num2cell([z_drive, z_prop, A.seats(own).z]), 'seat', num2cell([NaN, NaN, own]));
P.points(2 + find(strcmp({A.seats(own).role}, 'qj'))).id = 'thrust';
P.masses = [repmat(z_drive, numel(gear), 1), 1e-3 * reshape([gear.m], [], 1), zeros(numel(gear), 2); ...
    z_prop, 1e-3 * in.m_prop, 1e3 * in.Ip_prop * [1/2, 1]];

% ---- the bearings
list = D.bearings(strcmp({D.bearings.key}, 'prop_QJ') | startsWith({D.bearings.key}, 'prop_roller'));
picks = gbd.calc.bearing.designSets(res);
P.springs = struct('seat', {}, 'role', {}, 'K', {}, 'power', {}, 'count', {}, 'd_w', {}, 'l_w', {}, 'C0', {}, 'name', {});
for i = own
    key = 'prop_QJ';
    if strcmp(A.seats(i).role, 'roller')
        ends = {'prop_roller_in', 'prop_roller_out'};
        key = ends{1 + (i == rollers(2))};
    end
    b = list(strcmp({list.key}, key));
    s = gbd.calc.bearing.springLaw(b, picks(strcmp({D.bearings.key}, key)).values, in.shaft_E);
    P.springs(end + 1) = struct('seat', i, 'role', A.seats(i).role, 'K', s.K, 'power', s.power, 'count', s.count, 'd_w', s.d_w, ...
        'l_w', s.l_w, 'C0', s.C0, 'name', s.name);
end

% ---- the loads
P.teeth = teethOf(D, Q);
P.sets = struct('label_tr', {}, 'label_en', {}, 'housing', {}, 'over', {}, 'nz', {}, 'thrust', {}, 'torque', {}, ...
    'moment', {}, 'F', {}, 'app', {});
for k = [2 4 1]
    s = A.sets(k);
    slope = NaN(1, numel(own));
    for j = find(strcmp({A.seats(own).role}, 'roller'))
        slope(j) = slopeOf(D, 1 + (own(j) == rollers(2)), s.given, in);
    end
    P.sets(end + 1) = struct('label_tr', s.label_tr, 'label_en', s.label_en, 'housing', k, 'over', s.given(1), 'nz', s.given(2), ...
        'thrust', s.given(4), 'torque', 1e3 * s.given(1) * in.T_prop, 'moment', 1e3 * s.given(3), ...
        'F', s.F - evenly(A.seats(own), s.load(1:3, own), size(s.F, 2)), ...
        'app', struct('force', s.load(1:3, own), 'slope', slope));
end
[P.n, P.n_max, P.blades] = deal(W.n, W.n_max, in.propeller(3));
P.app = struct('n_fwd', W.n_fwd, 'n_bwd', W.n_bwd);
P.turn = 1 - 2 * ~any(strcmp(D.arch, {'M0', 'M1'}));
P.g = 1e3 * in.g;
P.tilt = [];
end

function F = evenly(seats, load, N)
% The forces load, 3xB, of the bearings on their seats, each spread over the N nodes by the area of each: as ANSYS spreads them.
F = zeros(3, N);
for i = 1:numel(seats)
    s = seats(i);
    F(:, s.nodes) = F(:, s.nodes) + load(:, i) * s.share / sum(s.share);
end
end

function s = stepsOf(p)
% The outer diameter of the drawn shaft from step to step; a step of less than 1 mm, a chamfer, joins the next one.
q = p.features(1).args.profile;
xy = vertcat(q.p);                                   % (r, z), from and to of every line and arc
r_i = min(xy(:, 1));
z = uniquetol(sort(xy(:, 2)), 1e-9);
z = z([true; diff(z) > 1]);
z(end) = max(xy(:, 2));
s = zeros(numel(z) - 1, 4);
for k = 1:numel(z) - 1
    middle = (z(k) + z(k + 1)) / 2;
    r = r_i;
    for j = 1:numel(q)
        e = q(j).p;
        if min(e(:, 2)) < middle && max(e(:, 2)) > middle
            r = max(r, interp1(e(:, 2), e(:, 1), middle));
        end
    end
    s(k, :) = [z(k), z(k + 1), 2 * r, 2 * r_i];
end
s(:, 1:2) = s(:, 1:2) + p.instances(1).t(3);
end

function t = teethOf(D, Q)
% The teeth that press on the propeller shaft, with F_t = 2 T/d, F_r = F_t tan α_n/cos β, F_a = F_t tan β on its gear.
t = struct('x', {}, 'y', {}, 'z', {}, 'T', {}, 'd', {}, 'alpha', {}, 'beta', {}, 'Ft', {}, 'Fr', {}, 'Fa', {}, 'F', {});
axisOf = @(name) Q.layout.axes(strcmp({Q.layout.axes.name}, name)).xy;
switch D.arch                                        % where the driving gear is, which way it turns, whose thread it has
    case 'M0'
        [from, sense, hand] = deal({axisOf('input')}, -1, 1);
    case 'M3'
        [from, sense, hand] = deal({axisOf('idler_1'), axisOf('idler_2')}, 1, 0);
    otherwise                                        % a planet carrier turns it: a torque without a force across the axis
        return
end
e = D.meshes(end);
g = e.ref.g;
wheel = Q.parts(strcmp({Q.parts.id}, 'gear'));
z = wheel.instances(1).t(3) + wheel.gear.b / 2;
T = e.ref.r.Ft * g.d2 / 2000;
beta = g.beta;
alpha = atan(tan(g.alpha_t) * cos(beta));
for j = 1:numel(from)
    u = from{j} / norm(from{j});                     % from the axis of the shaft to the tooth contact
    Ft = 2000 * T / g.d2;
    Fr = Ft * tan(alpha) / cos(beta);
    Fa = Ft * tan(beta);
    along = sense * [u(2), -u(1)];                   % the way the driving gear pushes the teeth
    t(end + 1) = struct('x', u(1) * g.d2 / 2, 'y', u(2) * g.d2 / 2, 'z', z, 'T', T, 'd', g.d2, 'alpha', alpha * 180 / pi, ...
        'beta', beta * 180 / pi, 'Ft', Ft, 'Fr', Fr, 'Fa', Fa, 'F', [Ft * along - Fr * u, -hand * sense * Fa]); %#ok<AGROW>
end
end

function s = slopeOf(D, end_, given, in)
% The slope [rad] of the shaft in a roller bearing as the app has it (gbd.arch.parts, psi), its housing stiff: end_ 1 for the
% inner, 2 for the outer one. Where teeth press on the shaft the app has it for the rated load alone.
key = {'prop_roller_in', 'prop_roller_out'};
s = NaN;
c = D.shafts(strcmp({D.shafts.key}, 'prop')).crit;
sh = D.shafts(strcmp({D.shafts.key}, 'prop'));
if any(strcmp(D.arch, {'M0', 'M3'}))
    if given(1) == 1 && given(3) > 0
        s = D.bearings(strcmp({D.bearings.key}, key{end_})).psi;
    end
    return
end
q = gbd.calc.shaft.deflection('overhung', sh.d_o, sh.d_i, c.L, abs(given(2) * in.m_prop * in.g + given(3) * 1e3 / c.a), [], c.a, in.shaft_E);
both = [q.theta_A, q.theta_B];
s = both(end_);
end
