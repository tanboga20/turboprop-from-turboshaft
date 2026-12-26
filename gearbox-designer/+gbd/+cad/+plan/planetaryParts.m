function [parts, on, drive, hold, mount] = planetaryParts(in, x)
%PLANETARYPARTS The parts of a planetary stage, with the shaft that drives its sun.
%   [parts, on, drive, hold, mount] = gbd.cad.plan.planetaryParts(in, x)
%
%   in: the inputs of the run (res.R.in). Fields of x, lengths in mm in the frame of the
%   assembly:
%     t, s      the tooth set (zs, zp, zr, N) and the sized stage (m, b, ds, dp, dr, brg,
%               m_planet), with srcT and srcS, their places in the design ('L.t.', 'L.s2.')
%     tag       '' or the digit of the stage in the part ids; group 1 or 2
%     z         the first face of the sun, the planets and the ring, as in the 3-D view. The
%               plates of the carrier stand planet_side_clearance off the planets, on the
%               outside: the view and the mass model have them touch
%     D_h, srcD the outer diameter of the ring and its place in the design
%     D_case    the outer diameter of the shell round the ring in the design
%     ringOn    the housing half that holds the ring
%     hub       what the carrier drives: d (the bore of plate B), L (the hub beyond the
%               plate), size (of gbd.cad.plan.splineHub), src, on (the id of the shaft), and ring,
%               the radii of the rim of a coupling with thin discs that lies on the bosses of
%               flexible pins (left out: none)
%     drive     the shaft of the sun as gbd.cad.plan.shaftPart takes it, with id; its
%               station of the role 'spline' that starts at z carries the sun
%     mass      sun, planets (all N), ring and carrier of the mass model [kg]
%     mount     how the planets sit on the carrier (gbd.calc.housingfea.planetMount); left out:
%               as the design has them, 'straddle'
%   parts, in this order: the drive shaft, 'sun', 'planet', 'planet_pin', 'planet_rollers',
%   'ring', 'carrier', each with the tag. With plain planet bearings (gbd.arch.stage.isPlain)
%   there are no rollers: the pin is the journal. A sun that has to be cut on its shaft
%   (gbd.cad.plan.rimOf) is one part with it, 'sun', and the drive shaft is left out. on:
%   rows {part, the part it sits on}. drive: the id of the part that has become the drive
%   shaft. hold: what holds the ring in its half (gbd.cad.plan.ringHold), for the short-time
%   torque K_over T_s z_r/z_s; the grooves of its pins are cut into the ring.
%
%   The ring is cut to gbd.calc.planetary.ringTip, clear of the planets' root fillets; the
%   design's own sizing takes the full addendum. Turns: the sun 0, each planet in mesh with
%   the sun, the ring in mesh with the first planet, which holds for all of them when the
%   stage can be assembled.
%   The mass model counts planet and rollers together, and the pins with the carrier; here
%   each has its share by the formula of the model (planet_stage, rgb_mass 'carrier').

[t, s, tag, N] = deal(x.t, x.s, x.tag, x.t.N);
[mount, sel] = deal([]);
if isfield(x, 'mount') && ~gbd.arch.stage.isPlain(s.brg)
    mount = gbd.calc.housingfea.planetMount(x.mount, t, s, in, gbd.cad.plan.plateOf(x.hub.d, x.hub.L));
    mount.T = in.T_prop;                   % its friction belongs to this torque
    if strcmp(x.mount, 'spherical')
        [s.brg.d_pin, s.brg.D_or, s.brg.L_w] = deal(mount.d_pin, mount.D_rw, mount.B);
        sel = struct('designation', mount.designation, 'd', mount.d_pin, 'D', mount.D_rw, 'B', mount.B, ...
            'catalog_ref', ['data/bearings_spherical.csv, ' mount.designation]);
    end
end
[tc, tcFrom] = gbd.cad.plan.carrierPlate(s);
side = gbd.cad.rule('planet_side_clearance');
zP = x.z;
zA = zP - side - tc;                       % the outer face of plate A
a = (s.ds + s.dp) / 2;
theta = 90 + 180 / N + 360 * (0:N - 1).' / N;
at = a * [cosd(theta), sind(theta)];
plain = gbd.arch.stage.isPlain(s.brg);
id = struct('sun', ['sun' tag], 'planet', ['planet' tag], 'pin', ['planet_pin' tag], ...
    'rollers', ['planet_rollers' tag], 'ring', ['ring' tag], 'carrier', ['carrier' tag]);
gearOf = @(z, mate) struct('z', z, 'mn', s.m, 'alpha_n', in.alpha_n, 'b', s.b, 'mate', mate);
srcOf = @(z) struct('z', [x.srcT z], 'mn', [x.srcS 'm'], 'alpha_n', 'in.alpha_n', ...
    'beta', 'calc:gear_geometry', 'x', 'calc:gear_geometry', 'b', [x.srcS 'b']);

phiP = gbd.cad.plan.meshPhase(theta, t.zs, 0, t.zp, false);
phiR = gbd.cad.plan.meshPhase(theta(1), t.zp, phiP(1), t.zr, true);

% the sun and its shaft
d_o = x.drive.sh.d_o;
G = gearOf(t.zs, id.planet);
opts = struct('group', x.group, 'src', srcOf('zs'));
if gbd.cad.plan.rimOf({'', ''}, s.ds, s.m, d_o)
    st = x.drive.stations;
    st(strcmp({st.role}, 'spline') & abs([st.z0] - zP) < 1e-9).role = 'teeth';
    x.drive.stations = st;
    G.phase = 0;
    x.drive.mass = x.drive.mass + x.mass.sun;
    sun = gbd.cad.plan.shaftPart(id.sun, x.drive, G, opts);
    parts = {sun};
    on = {id.sun, 'housing_rear'};
    drive = id.sun;
else
    opts.src.bore = [x.drive.src 'd_o'];
    opts.src.hub_len = opts.src.b;
    sun = gbd.cad.part.gear(id.sun, G, struct('bore', d_o, 'chamfer', gbd.cad.rule('shoulder_fillet'), ...
        'web', gbd.cad.plan.webOf(in)), opts);
    sun.mass_model_kg = x.mass.sun;
    parts = {gbd.cad.plan.shaftPart(x.drive.id, x.drive), gbd.cad.plan.place(sun, [0 0 zP])};
    on = {x.drive.id, 'housing_rear'; id.sun, x.drive.id};
    drive = x.drive.id;
end

% the planets, their pins and rollers
rho = in.rho_steel * pi / 4;
rollers = 0;
if ~plain
    rollers = s.brg.Z * rho * s.brg.D_w^2 * s.brg.L_w;
end
x.mass.planets = x.mass.planets + (rho * N * (x.s.brg.D_or^2 - s.brg.D_or^2)) * s.b;   % another bore in the planet
opts = struct('group', x.group, 'qty', N, 'src', srcOf('zp'));
opts.src.bore = [x.srcS 'brg.D_or'];
planet = gbd.cad.part.gear(id.planet, gearOf(t.zp, id.sun), ...
    struct('bore', s.brg.D_or, 'bore_type', 'raceway'), opts);
planet.mass_model_kg = x.mass.planets / N - rollers;
parts{end + 1} = gbd.cad.plan.place(planet, [at, repmat(zP, N, 1)], phiP);
on(end + 1, :) = {id.planet, id.pin};

d_pin = s.brg.d_pin;
flex = [];
if ~isempty(mount) && strcmp(mount.kind, 'flexpin')
    flex = mount.flex;
    flex.ring = [];
    if isfield(x.hub, 'ring')
        flex.ring = x.hub.ring;
    end
end
bore = gbd.cad.rule('pin_bore_ratio') * d_pin;
between = [x.srcS 'b, rule:planet_side_clearance'];
pin = gbd.cad.part.pin(id.pin, d_pin, s.b + 2 * (side + tc), bore, struct('b', s.b + 2 * side, ...
    'group', x.group, 'qty', N, 'src', struct('d', [x.srcS 'brg.d_pin'], ...
    'L', [between ', ' tcFrom], 'b', between)));
pin.mass_model_kg = rho * (d_pin^2 - (0.5 * d_pin)^2) * (s.b + 2 * tc);
if ~isempty(flex)
    model = pin.mass_model_kg;
    pin = gbd.cad.part.flexPin(id.pin, flex, struct('group', x.group, 'qty', N));
    pin.mass_model_kg = model;
end
parts{end + 1} = gbd.cad.plan.place(pin, [at, repmat(zA, N, 1)]);
on(end + 1, :) = {id.pin, id.carrier};

if ~plain
    q = gbd.cad.part.bearing(id.rollers, d_pin, s.brg.D_or, s.brg.L_w, 'planet_rollers', sel, struct( ...
        'rollers', struct('Z', s.brg.Z, 'D_w', s.brg.D_w), 'src', struct('d', [x.srcS 'brg.d_pin'], ...
        'D', [x.srcS 'brg.D_or'], 'B', [x.srcS 'brg.L_w'], 'Z', [x.srcS 'brg.Z'], 'D_w', [x.srcS 'brg.D_w'])));
    q.mass_model_kg = rollers;
    parts{end + 1} = gbd.cad.plan.place(q, [at, repmat(zP + (s.b - s.brg.L_w) / 2, N, 1)]);
    on(end + 1, :) = {id.rollers, id.pin};
end

% the ring and the carrier
s.dar = gbd.calc.planetary.ringTip(t.zp, t.zr, s.m, in.alpha_n);
G = gearOf(t.zr, id.planet);
G.da = s.dar;
opts = struct('group', x.group, 'src', srcOf('zr'));
opts.src.da = 'calc:gbd.calc.planetary.ringTip';
opts.src.D_out = x.srcD;
hold = gbd.cad.plan.ringHold(G, x.D_h, zP + [0 s.b], 1 - 2 * strcmp(x.ringOn, 'housing_front'), ...
    in.K_over * s.Ft_mesh * s.ds * N / 2000 * t.zr / t.zs, phiR, gbd.cad.plan.wallOf(in), x.D_case, gbd.mat.of(in, 'housing'));
opts.pins = struct('d', hold.d, 'at', hold.at_ring);
ring = gbd.cad.part.ring(id.ring, G, x.D_h, opts);
ring.mass_model_kg = x.mass.ring;
parts{end + 1} = gbd.cad.plan.place(ring, [0 0 zP], phiR);
on(end + 1, :) = {id.ring, x.ringOn};

carrier = gbd.cad.part.carrier(id.carrier, t, s, struct('d', x.hub.d, 'L', x.hub.L, ...
    'D', x.hub.size.D, 'least', x.hub.size.least), flex);
carrier = gbd.cad.plan.sources(carrier, {'hub', x.hub.src; 's.', x.srcS; 't.', x.srcT});
for k = find(strcmp({carrier.params.name}, 'hub_length'))      % none with a raised rim instead of a hub
    carrier.params(k).source = 'layout';
end
carrier.group = x.group;
carrier.mass_model_kg = x.mass.carrier - N * pin.mass_model_kg;
parts{end + 1} = gbd.cad.plan.place(carrier, [0 0 zA]);
on(end + 1, :) = {id.carrier, x.hub.on};
parts = [parts{:}];
end
