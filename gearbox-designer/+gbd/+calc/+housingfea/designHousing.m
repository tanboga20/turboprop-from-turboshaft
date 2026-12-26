function [H, other] = designHousing(res, limit, reversed, Q)
%DESIGNHOUSING The housing of a design, its bearing seats and what they carry.
%   H = gbd.calc.housingfea.designHousing(res) for the selected design of a gbd.run result
%   res (M0 to M4), [] without one. The housing is that of the CAD plan (gbd.cad.partPlan with
%   no bearing selected), and so are the places of its gears and bearings: what is analysed is
%   what is built. Lengths in mm in the frame of the plan: z along the propeller axis from the
%   rear face, y towards the input axis. H has the fields
%     outline   rows [x y D], the outline of the housing round the stages
%     L         the length of this outline from the rear face, without the noses
%     nose_d, nose, back   the inner diameter of the noses round the propeller shaft, and how
%               far they reach in front of L and behind the rear face; 0 for none
%     joint, plate   the parting plane, or the rear face of the plate between two stages and
%               its thickness (0 for none)
%     wall      the thickness of the shell, thick those of all zones (gbd.cad.plan.thickness)
%     ribs      n, t and L of the gussets round the noses (gbd.cad.plan.ribs), [] for none
%     walls     the middle planes of the inner walls beside those that
%               gbd.calc.housingfea.castParts makes itself
%     seats     struct array: part ('input', 'mid', 'idler_r', 'idler_l', 'prop', 'ring1',
%               'ring2'), role ('roller', 'qj', 'ring', 'liner', the length of a steel liner
%               beside its bearings, 'pass', a hole without a bearing, or 'relief', room for a
%               gear cut out of the bosses of the plate), x, y, D, B, z0 (the first face) and
%               F, [Fx Fy Fz Mz] on the housing [N, N m]. D of a bearing in a liner is the
%               outside of the liner, the bore of the housing: the liner passes the force on
%               where the bearing stands
%               and steel, the walls of the outer ring of a roller bearing, (D - d)/8 with the raceway of
%               gbd.therm.play, and of its liner [mm], 0 for none
%     masses    struct array: part, m [kg], z, Id [kg m²]: what turns with each shaft, and
%               the inertia of the propeller about its diameter
%     meshes    struct array: name, a, b (the parts it joins), width, dir (the direction of
%               the force on a in the section [deg]; NaN for planets in their ring), w (line
%               load F_t K_γ/b [N/mm]), c (c_γβ [N/(mm µm)]), KHb of the sizing, KHb_made, the
%               part of making and mounting in it, SH and SF
%               (the safety factors against pitting and tooth root breakage at the rated torque
%               with that KHb, a ring with the shorter teeth it is made with; NaN at the limit
%               load, which is too short to tire the teeth), f (the
%               meshing frequency at the rated speed [Hz])
%     blades    of the propeller, [] when the project has none
%     drive     how the propeller shaft drives its gear or carrier (gbd.cad.plan.coupling): type
%               'coupling', 'gear' or 'none', T the torque through it [N m], n the planets of
%               the carrier, z1 and z2 the middles of its joints (for 'gear' both the one);
%               'diaphragm' for flexible diaphragms in place of the splines, with k, the
%               stiffness of one of them [N m/rad], and angle, what it may tilt [mrad]; mount,
%               how the planets sit on the carrier (gbd.calc.housingfea.planetMount)
%
%   Loads, all in the static balance of each shaft at these places: the gear forces F_t, F_r
%   and F_a at the rated torque, F_a with its couple; on the propeller shaft the weight of
%   the propeller, the moment M_1P in the plane of the weight and the largest thrust of the
%   mission. A roller takes the radial force, the four-point bearing the axial one alone (it
%   is radially free: rgb_inputs). A ring gear passes the torque T_c - T_s of its
%   stage. The input turns about -z and its gear is right-handed, so that the axial force of
%   the gear of M0 adds to the thrust, as its sizing takes it. Masses are those of the drawn
%   parts, as gbd.cad.designMass adds them up.
%   H = gbd.calc.housingfea.designHousing(res, true) gives the limit load: the torque K_over
%   times as large, the weight nz_gyro times, the moment of the propeller by
%   gbd.arch.layout.limitMoment in place of M_1P, and the limit thrust (the inputs of the run, as its shafts take them).
%   H = gbd.calc.housingfea.designHousing(res, limit, true) turns the moment of the propeller
%   round, against that of the weight. The bearings are sized with the two added. The housing
%   needs both senses: weight, gear forces and the thrust on a wall that is not round tilt the
%   shaft in this plane too, so that a moment of the one sense hides part of that tilt and one
%   of the other adds to it.
%   A fourth input is the plan of the design where it is there already. [H, other] = ... gives with
%   other the same load with the moment of the propeller turned round.

[H, other] = deal([]);
P = gbd.arch.parts(res);
if isempty(P.arch)
    return
end
if nargin < 4
    Q = gbd.calc.shared.designPlan(res);
end
in = res.R.in;
[torque, nz, M_prop, thrust] = deal(1, 1, in.M_1P, max(in.thrust_spectrum(:, 2)));
if nargin > 1 && limit
    [torque, nz, M_prop, thrust] = deal(in.K_over, in.nz_gyro, gbd.arch.layout.limitMoment(in), in.thrust);
end
if nargin > 2 && reversed
    M_prop = -M_prop;
end
seats = struct('part', {}, 'role', {}, 'x', {}, 'y', {}, 'D', {}, 'B', {}, 'z0', {}, 'F', {}, 'steel', {}, 'play', {}, 'spread', {});
masses = struct('part', {}, 'm', {}, 'z', {}, 'Id', {});
meshes = struct('name', {}, 'a', {}, 'b', {}, 'width', {}, 'dir', {}, 'w', {}, 'c', {}, 'KHb', {}, 'KHb_made', {}, 'SH', {}, 'SF', {}, 'f', {}, 'helix', {}, ...
    'crown', {});
MADE = gbd.audit.limit('load_spread', 'N');          % the face load factor of making and mounting alone
H = shape(Q);
rgb = @(id) Q.parts(strcmp({Q.parts.id}, id));
axisOf = @(name) Q.layout.axes(strcmp({Q.layout.axes.name}, name)).xy;

% ---- the gears between their bearings, and the rings
propLoads = zeros(0, 6);                             % x y z and F of the gear on this shaft
made = gbd.calc.planetary.madeRing(res);
carrierOn = 'prop';
if any(strcmp(Q.layout.coupling.type, {'coupling', 'diaphragm'}))   % a carrier on a coupling hangs in its ring
    carrierOn = sprintf('ring%d', numel(P.planetary));
end
switch P.arch
    case {'M0', 'M1'}
        a = axisOf('input');
        g = P.meshes(1).ref.g;
        zg = middle('gear');
        F = torque * pairLoad(P.meshes(1), a, [0 0], -1, 1);
        onGear = [0, g.d2 / 2, zg, -F];
        shaft('pinion', 'input', a, [0, -g.d1 / 2, zg, F]);
        mass('input', rgb('pinion').mass_kg, zg);
        driven = 'prop';
        if P.arch == "M1"
            driven = 'mid';
            shaft('mid', driven, [0 0], onGear);
            mass(driven, massOf({'mid_shaft', 'sun'}), middle('planet'));
            planetary(1, 1);
        else
            propLoads = onGear;
        end
        mass(driven, rgb('gear').mass_kg, zg);
        pairMesh('mesh1', 1, 'input', driven, F);
    case {'M2', 'M4'}
        for k = 1:numel(P.planetary)
            planetary(k, -1);
        end
    case 'M3'
        a = axisOf('input');
        [g1, g2] = deal(P.meshes(1).ref.g, P.meshes(2).ref.g);
        [z1, z2] = deal(middle('idler_gear'), middle('gear'));
        names = {'idler_r', 'idler_l'};
        onInput = zeros(0, 6);
        for i = 1:2
            c = axisOf(sprintf('idler_%d', i));
            F1 = torque * pairLoad(P.meshes(1), a, c, -1, 0);
            F2 = torque * pairLoad(P.meshes(2), c, [0 0], 1, 0);
            u = (c - a) / norm(c - a);
            v = -c / norm(c);
            onInput = [onInput; u * g1.d1 / 2, z1, F1]; %#ok<AGROW>
            propLoads = [propLoads; -v * g2.d2 / 2, z2, -F2]; %#ok<AGROW>
            shaft('idler', names{i}, c, [-u * g1.d2 / 2, z1, -F1; v * g2.d1 / 2, z2, F2]);
            mass(names{i}, rgb('idler_gear').mass_kg, z1);
            mass(names{i}, rgb('idler_pinion').mass_kg, z2);
            pairMesh('mesh1', 1, 'input', names{i}, F1);
            pairMesh('mesh2', 2, names{i}, 'prop', F2);
        end
        shaft('pinion', 'input', a, onInput);
        mass('input', rgb('pinion').mass_kg, z1);
        mass('prop', rgb('gear').mass_kg, z2);
end

% ---- the propeller shaft
b = bearings(Q, 'prop', [0 0], res);
b = b(strcmp({b.role}, 'roller'));
mid = [b.z0] + [b.B] / 2;                           % the first and the last of its bearings
zp = max(mid) + in.prop_overhang;
first = numel(seats);
propLoads = [propLoads; 0, 0, zp, 0, -nz * in.m_prop * in.g, thrust];
turned = [];
if nargout > 1
    shaft('prop', 'prop', [0 0], propLoads, [-M_prop * 1000, 0]);
    [turned, seats] = deal(seats(first + 1:end), seats(1:first));
end
shaft('prop', 'prop', [0 0], propLoads, [M_prop * 1000, 0]);
mass('prop', rgb('prop_shaft').mass_kg, (min(mid) + zp) / 2);
mass('prop', in.m_prop, zp);
if isfield(in, 'Ip_prop') && isscalar(in.Ip_prop) && in.Ip_prop > 0
    masses(end).Id = in.Ip_prop / 2;
end

% ---- the holes without a bearing: the shaft of a sun, the propeller shaft, idler pinions
c = Q.layout.cast;
for q = c.walls
    for hole = q.passes.'
        if q.name == "rear" && H.back > 0 && abs(hole(3) - H.nose_d) < 1e-9
            continue                                 % the opening of the nose behind the rear wall
        end
        faces = q.z + [-1 1] * H.wall / 2;
        if q.name == "stage"
            faces = c.joint;
        elseif q.name == "rear" && H.back == 0
            faces = [0, H.wall];
        end
        seat(whose(hole), 'pass', hole, faces);
    end
end
for r = reshape(c.relief, [], 5).'
    seat('prop', 'relief', r, r(4:5));
end

H.KAv = in.f.Kv;                                    % the limit load has its overload already
if torque == 1
    H.KAv = in.f.KA * in.f.Kv;
end
H.blades = [];
if isfield(res.params, 'prop_blades') && isscalar(res.params.prop_blades) && isfinite(res.params.prop_blades)
    H.blades = res.params.prop_blades;
end
K = Q.layout.coupling;
H.drive = struct('type', K.type, 'T', torque * in.T_prop, 'n', 1, 'z1', NaN, 'z2', NaN, 'k', NaN, 'angle', NaN, 'mount', []);
if any(strcmp(K.type, {'coupling', 'diaphragm'}))
    [H.drive.n, H.drive.z1, H.drive.z2] = deal(P.planetary(end).N, K.z_carrier, K.z_shaft);
    if strcmp(K.type, 'diaphragm')
        [H.drive.k, H.drive.angle] = deal(K.k, 1000 * K.angle);
    end
    H.drive.mount = Q.layout.mount;
elseif strcmp(K.type, 'gear')
    [H.drive.z1, H.drive.z2] = deal(K.z_shaft);
end
H.seats = seats;
H.masses = masses;
H.meshes = meshes;
if nargout > 1
    other = H;
    other.seats(first + (1:numel(turned))) = turned;
end

    function z = middle(id)
        % The middle of the teeth of a gear with a part of its own.
        p = rgb(id);
        z = p.instances(1).t(3) + p.gear.b / 2;
    end

    function m = massOf(ids)
        % The mass of all pieces of the parts ids together; a sun cut on its shaft is one part with it.
        p = Q.parts(ismember({Q.parts.id}, ids));
        m = sum([p.qty] .* [p.mass_kg]);
    end

    function part = whose(hole)
        % The shaft that goes through a hole of a wall.
        part = 'prop';
        if abs(hole(1)) > 1e-6
            part = ['idler_' char('l' + ('r' - 'l') * (hole(1) > 0))];
        elseif any(strcmp(P.arch, {'M2', 'M4'}))
            part = 'input';
        end
    end

    function seat(part, role, x, z)
        seats(end + 1) = struct('part', part, 'role', role, 'x', x(1), 'y', x(2), 'D', x(3), 'B', z(2) - z(1), ...
            'z0', z(1), 'F', [0 0 0 0], 'steel', [0 0], 'play', 0, 'spread', 0);
    end

    function mass(part, m, z)
        masses(end + 1) = struct('part', part, 'm', m, 'z', z, 'Id', 0);
    end

    function shaft(name, part, xy, loads, couple)
        % The seats of a shaft with the loads and couple of balance.
        if nargin < 5
            couple = [0 0];
        end
        own = bearings(Q, name, xy, res);
        onSeats = balance(own, loads, couple);
        for n = 1:numel(own)
            seat(part, own(n).role, [xy, own(n).D], own(n).z0 + [0, own(n).B]);
            [seats(end).F, seats(end).steel, seats(end).play, seats(end).spread] = ...
                deal(onSeats(n, :), own(n).steel, own(n).play, own(n).spread);
        end
        for q = linersOn(Q, xy).'
            edge = q(2);
            for o = own([own.z0] > q(2) - 1e-6 & [own.z0] < q(3))
                if o.z0 > edge + 1e-6
                    seat(part, 'liner', [xy, q(1)], [edge, o.z0]);
                end
                edge = o.z0 + o.B;
            end
            if q(3) > edge + 1e-6
                seat(part, 'liner', [xy, q(1)], [edge, q(3)]);
            end
        end
    end

    function r = ringOf(k)
        % The ring of stage k as it is made, [] where it has its full teeth.
        r = made(strcmp({made.label_en}, P.planetary(k).label_en));
    end

    function planetary(k, sense)
        % The ring of planetary stage k in its seat; the last carrier turns with the propeller
        % shaft.
        q = P.planetary(k);
        tag = '';
        if P.arch == "M2"
            tag = sprintf('%d', k);
        end
        name = sprintf('ring%d', k);
        z = rgb(['ring' tag]).instances(1).t(3);
        w = Q.layout.cast.walls([Q.layout.cast.walls.ring]);
        seat(name, 'ring', w(k).seats, w(k).seats(5) + [0 w(k).seats(4)]);
        seats(end).F(4) = -sense * torque * q.Ts * q.zr / q.zs;
        mass(name, rgb(['ring' tag]).mass_kg, z + q.b / 2);
        if k < numel(P.planetary)
            return
        end
        carrier = {['carrier' tag], ['planet' tag], ['planet_pin' tag], ['planet_rollers' tag], 'coupling_hub', 'coupling_disc'};
        mass(carrierOn, massOf(carrier), z + q.b / 2);
        fm = q.zs * q.ns / (1 + q.zs / q.zr) / 60;
        planetMesh('mesh_ring', '_pr', name, ringOf(k));
        sun = 'sun';                                  % without bearings: its planets hold it
        if P.arch == "M1"                             % this one sits on a shaft with bearings
            sun = 'mid';
        end
        planetMesh('mesh_sun', '_sp', sun, []);

        function planetMesh(id, key, other, ring)
            e = P.meshes(strcmp({P.meshes.key}, [q.key key]));
            [line, stiff] = lineLoad(e);
            [SH, SF] = safety(e, ring);
            meshes(end + 1) = struct('name', id, 'a', 'prop', 'b', other, 'width', q.b, 'dir', NaN, ...
                'w', torque * line, 'c', stiff, 'KHb', e.f.KHb, 'KHb_made', MADE, 'SH', SH, 'SF', SF, 'f', fm, 'helix', 0, 'crown', 0);
        end
    end

    function [SH, SF] = safety(e, ring)
        % The safety factors of the mesh e at the rated torque.
        r = e.ref.r;
        [SH, SF] = deal(r.S_H, min(r.S_F1, r.S_F2));
        if ~isempty(ring)
            [SH, SF] = deal(ring.SH, ring.SF);
        end
        if torque ~= 1
            [SH, SF] = deal(NaN);
        end
    end

    function pairMesh(name, k, a, b, F)
        e = P.meshes(k);
        [line, stiff] = lineLoad(e);
        [SH, SF] = safety(e, []);
        [slope, crown] = gbd.calc.housingfea.helixOf(res, a, b);
        meshes(end + 1) = struct('name', name, 'a', a, 'b', b, 'width', e.b, 'dir', atan2d(F(2), F(1)), ...
            'w', torque * line, 'c', stiff, 'KHb', e.f.KHb, 'KHb_made', MADE, 'SH', SH, 'SF', SF, 'f', e.z1 * e.n1 / 60, ...
            'helix', slope, 'crown', crown);
    end
end

function H = shape(Q)
% The housing of the plan Q in the measures the page has.
c = Q.layout.cast;
t = c.thick;
of = @(k) c.zones(k, 2) - c.zones(k, 1);
own = find(isnan(c.zones(:, 3)));
H = struct('outline', c.circles, 'L', c.zones(own, 2), 'nose_d', 0, 'nose', 0, 'back', 0, 'joint', c.joint(1), ...
    'plate', c.joint(end) - c.joint(1), 'wall', t.shell, 'thick', t, 'walls', [], 'ribs', {c.ribs}, 'bolt', c.bolt);
if size(c.zones, 1) > own
    [H.nose, H.nose_d] = deal(of(own + 1), c.zones(own + 1, 3) - 2 * t.nose);
end
if own > 1
    [H.back, H.nose_d] = deal(of(1), c.zones(1, 3) - 2 * t.nose);
end
z = [c.walls(strcmp({c.walls.name}, 'inner')).z];
H.walls = z(H.nose == 0 | abs(z - (H.L - t.front / 2)) > 1e-6);
end

function b = bearings(Q, name, xy, res)
% The bearings of the plan Q on the shaft name with the axis xy, along z. play is how far
% the shaft can move across the bearing at the largest power, in the middle of the tolerances, spread how much more or
% less it is with the loosest and the tightest pair [µm] (seat_gap of gbd.size.runningOf for the design res).
b = struct('role', {}, 'D', {}, 'B', {}, 'z0', {}, 'steel', {}, 'play', {}, 'spread', {});
for p = Q.parts(startsWith({Q.parts.id}, ['brg_' name '_']))
    role = 'roller';
    if contains(p.id, '_qj')
        role = 'qj';
    end
    places = vertcat(p.instances.t);
    places = unique(round(places(:, 3), 6));
    ends = {'_rear', '_front'};                         % the names of alike places, as gbd.therm.bodies gives them
    if strcmp(name, 'prop')
        ends = {'_in', '_out'};
    end
    for o = reshape(p.instances, 1, [])
        if norm(o.t(1:2) - xy) < 1e-6
            D = p.bearing.D;
            own = linersOn(Q, xy);
            in = find(own(:, 2) < o.t(3) + 1e-6 & own(:, 3) > o.t(3) + p.bearing.B - 1e-6, 1);
            if ~isempty(in)
                D = own(in, 1);
            end
            steel = [(p.bearing.D - p.bearing.d) / 8, (D - p.bearing.D) / 2] * strcmp(role, 'roller');
            [play, spread, at] = deal(0, 0, p.id);
            if numel(places) > 1
                [~, k] = min(abs(places - o.t(3)));
                at = [p.id, ends{min(k, end)}];
            end
            hot = gbd.size.runningOf(res, at);
            if ~isempty(hot) && isfield(hot, 'seat_gap')
                g = hot.seat_gap(find(strcmp(hot.at, at), 1), :);
                if ~isempty(g) && all(isfinite(g))
                    [play, spread] = deal(mean(g), diff(g) / 2);
                end
            end
            b(end + 1) = struct('role', role, 'D', D, 'B', p.bearing.B, 'z0', o.t(3), 'steel', steel, ...
                'play', play, 'spread', spread); %#ok<AGROW>
        end
    end
end
[~, order] = sort([b.z0]);
b = b(order);
end

function rows = linersOn(Q, xy)
% The steel liners of the plan Q on the axis xy: rows [outside diameter, first and last face].
rows = zeros(0, 3);
for p = Q.parts(strcmp({Q.parts.kind}, 'liner'))
    value = @(id) p.params(strcmp({p.params.name}, id)).value;
    for o = reshape(p.instances, 1, [])
        if norm(o.t(1:2) - xy) < 1e-6
            rows(end + 1, :) = [value('D_out'), o.t(3) + [0, value('L')]]; %#ok<AGROW>
        end
    end
end
end

function F = balance(b, loads, couple)
% The forces [Fx Fy Fz Mz] of a shaft on its bearings b: loads rows [x y from the axis, z,
% Fx Fy Fz] [mm, N], couple [Mx My] [N mm]. The two rollers take what lies across the axis, the
% four-point bearing what lies along it.
r = find(strcmp({b.role}, 'roller'));
mid = [b(r).z0] + [b(r).B] / 2;
arm = loads(:, 3) - mid(1);
Mx = sum(loads(:, 2) .* loads(:, 6) - arm .* loads(:, 5)) + couple(1);
My = sum(arm .* loads(:, 4) - loads(:, 1) .* loads(:, 6)) + couple(2);
F = zeros(numel(b), 4);
F(r(2), 1:2) = [My, -Mx] / diff(mid);
F(r(1), 1:2) = sum(loads(:, 4:5), 1) - F(r(2), 1:2);
F(strcmp({b.role}, 'qj'), 3) = sum(loads(:, 6));
end

function [line, c] = lineLoad(e)
% The nominal line load F_t K_γ/b [N/mm] of a mesh part and its stiffness c_γβ.
line = e.ref.r.Ft * e.f.Kgam / e.b;
s = gbd.calc.shared.meshStiffness(e.ref.g, line * e.f.KA);
c = s.c_gb;
end

function F = pairLoad(e, from, to, sense, hand)
% The force on the driving gear of the mesh part e, on the axis from, by the gear on the axis
% to: sense its turn about +z, hand 1 for a right-handed driver, 0 for spur teeth.
u = (to - from) / norm(to - from);
v = sense * [-u(2), u(1)];
r = e.ref.r;
F = [-r.Ft * v - r.Fr * u, hand * sense * r.Fa];
end
