function X = designData(res, f0, f1)
%DESIGNDATA The meshes, bearings and turning discs of a design, for its loss model.
%   X = designData(res, f0, f1) reads gbd.arch.parts(res) at the maximum continuous power
%   (P_MC_kW of res.params; the design power without it). f0 and f1 are Palmgren's factors:
%   a number, or a struct with the fields roller, QJ and planet; without planet the planet
%   bearings get those of gbd.calc.efficiency.planetFactors. X has the fields
%     P         that power [W]
%     mesh      part label_tr label_en g T1 n1 count: a mesh with the torque [N·m] and
%               speed [rpm] of gear 1 (gbd.calc.efficiency.meshLoss)
%     bearing   part label_tr label_en d_m n F_t F_0 f0 f1 count film: the load F_t [N]
%               that follows the torque and the constant one F_0 across it, P1 =
%               hypot(F_t, F_0). film is [] for a rolling bearing; for a plain planet
%               bearing a struct with D, B [mm] and opt (gbd.arch.stage.plainPlanet), and
%               d_m, f0 and f1 are NaN
%     disc      part label_tr label_en d b n count (gbd.calc.efficiency.windageLoss)
%     T_oil     mean oil temperature [°C]: that of the inlet and half the rise of 30 K
%               (assumption of the app). The inlet is at 100 °C, T_oil 115;
%               with plain planet bearings at the temperature they were sized with
%               (gbd.arch.stage.plainOptions, the input T_oil_in_C)
%   One element stands for count alike ones. Without a design P is NaN and the arrays are
%   empty.
%   Choices (assumptions of the app where no source is named):
%     - the oil temperature above;
%     - torque: the design holds its loads at the design torque; the maximum continuous
%       torque is P_MC/P of it, at the same speeds;
%     - meshes of a planetary stage: gear speeds relative to the carrier, as NASA TM-83716
%       takes them; the mean load of the N planets, without K_gamma, since the loss of all
%       N is summed; M3 has two alike meshes per stage;
%     - planet bearing: the planet's speed relative to the carrier, the roller pitch
%       diameter D_pw of the design's own bearing (no catalogue bearing), the mean gear
%       load across the centrifugal one, which does not follow the torque; a plain one
%       has the friction power of its film at that load, with the clearance, the oil and
%       the feed it was sized with (gbd.arch.stage.plainOptions);
%     - main bearings: the shaft's speed, the outer ring standing still; the mean diameter
%       from the catalogue by the bore. The roller part of a gear shaft stands for the two
%       rollers of that shaft, both at the load of the heavier one; M3 has two idler
%       shafts. The load of the teeth and the thrust of a propeller QJ follow the torque,
%       weight and 1P moment of the propeller stay (gbd.calc.efficiency.bearingSplit);
%     - P1 is F_r of a roller bearing and 1.5 F_a of a QJ (Schaeffler medias, Friction
%       and increases in temperature: 1.5 F_a + 3.6 F_r);
%     - windage: absolute speeds of pinions, gears, suns, planets about their own axes and
%       the carriers (a disc over the planets, d_s + 2 d_p, as wide as the stage with its
%       two plates). The ring stands still.

none = @(f) cell2struct(cell(numel(f), 0), f, 1)';
X = struct('P', NaN, 'mesh', none({'part', 'label_tr', 'label_en', 'g', 'T1', 'n1', 'count'}), ...
    'bearing', none({'part', 'label_tr', 'label_en', 'd_m', 'n', 'F_t', 'F_0', 'f0', 'f1', 'count', 'film'}), ...
    'disc', none({'part', 'label_tr', 'label_en', 'd', 'b', 'n', 'count'}), 'T_oil', gbd.calc.efficiency.conditions().T_oil);
% a stand-in result without the sizing inputs has no loads to read
if isempty(res) || ~isstruct(res) || ~isfield(res, 'R') || ~isstruct(res.R) ...
        || ~isfield(res.R, 'in') || ~isfield(res.R.in, 'P')
    return
end
D = gbd.arch.parts(res);
if isempty(D.arch)
    return
end
in = res.R.in;
X.P = in.P;
if isfield(res, 'params') && isfield(res.params, 'P_MC_kW') && isfinite(res.params.P_MC_kW)
    X.P = 1000 * res.params.P_MC_kW;
end
k = X.P / in.P;
paths = 1 + strcmp(D.arch, 'M3');               % the two idler paths of M3

for m = D.meshes
    s = D.planetary(strcmp({D.planetary.entry}, m.entry));
    count = paths;
    if ~isempty(s)
        count = s.N;
    end
    X.mesh(end + 1) = struct('part', m.key, 'label_tr', m.label_tr, 'label_en', m.label_en, ...
        'g', m.ref.g, 'T1', k * m.T1, 'n1', m.n1, 'count', count);
    if isempty(s)
        % the one pinion on the input shaft and the one gear on the propeller shaft
        first = m.key(end) == '1';
        disc(m.key, 'pinion', m.ref.g.d1, m.b, m.n1, 1 + (paths - 1) * ~first);
        disc(m.key, 'gear', m.ref.g.d2, m.b, m.n1 * m.z1 / m.z2, 1 + (paths - 1) * first);
    end
end

for s = D.planetary
    r = s.ref;
    [~, plate] = rgb_mass('carrier', in, r.ds, r.dp, r.brg.d_pin, s.N, s.b);
    disc(s.key, 'sun', r.ds, s.b, s.ns, 1);
    disc(s.key, 'planet', r.dp, s.b, r.n_c - r.n_p_rel, s.N);
    disc(s.key, 'carrier', r.ds + 2 * r.dp, s.b + 2 * plate, r.n_c, 1);
    label = gbd.calc.shared.say('efficiency_part_planet_bearing', s.key(end));
    if strcmp(s.bearing, 'plain')
        label = gbd.calc.shared.say('efficiency_part_planet_plain', s.key(end));
        own = {NaN, NaN, NaN};
        film = struct('D', r.brg.D_or, 'B', r.brg.L_w, 'opt', gbd.arch.stage.plainOptions(in));
        X.T_oil = gbd.calc.efficiency.conditions(in).T_oil;
    else
        [own0, own1] = gbd.calc.efficiency.planetFactors(r.brg.L_w, r.brg.D_w, r.brg.d_pin);
        own = {r.brg.D_pw, factor(f0, 'planet', own0), factor(f1, 'planet', own1)};
        film = [];
    end
    X.bearing(end + 1) = struct('part', s.key, 'label_tr', label{1}, 'label_en', label{2}, ...
        'd_m', own{1}, 'n', r.n_p_rel, 'F_t', k * r.brg.F_gear / s.Kgam, 'F_0', r.brg.F_c, ...
        'f0', own{2}, 'f1', own{3}, 'count', s.N, 'film', film);
end

gear = 0;                                       % what a gear on the propeller shaft adds to its rollers
if isfield(res.R.best, 'prop') && isfield(res.R.best.prop, 'gear')
    gear = hypot(res.R.best.prop.gear.R1, res.R.best.prop.gear.R2);
end
for b = D.bearings
    count = 1;
    if endsWith(b.key, '_roller')
        count = 2;
    end
    if startsWith(b.key, 'idler')
        count = count * paths;
    end
    F = b.F(:, 2) + 1.5 * b.F(:, 3);            % one of the two is zero
    [slope, F_0] = gbd.calc.efficiency.bearingSplit(b.key, F, in.mission(:, 2), gear);
    % the design adds the two; across each other they give the same load here
    F_t = sqrt((k * slope + F_0)^2 - F_0^2);
    X.bearing(end + 1) = struct('part', b.key, 'label_tr', b.label_tr, 'label_en', b.label_en, ...
        'd_m', gbd.calc.efficiency.meanDiameter(b.type, b.d), 'n', b.n, 'F_t', F_t, 'F_0', F_0, ...
        'f0', factor(f0, b.type), 'f1', factor(f1, b.type), 'count', count, ...
        'film', []);
end

    function disc(part, name, d, b, n, count)
        % A turning disc of the stage part.
        t = gbd.calc.shared.say(['efficiency_part_' name], part(end));
        X.disc(end + 1) = struct('part', part, 'label_tr', t{1}, 'label_en', t{2}, 'd', d, ...
            'b', b, 'n', abs(n), 'count', count);
    end
end

function x = factor(f, type, own)
% The factor of a bearing type: a number for every type, or a field of a struct; own where the
% struct has none.
x = f;
if isstruct(f)
    x = [];
    if isfield(f, type)
        x = f.(type);
    end
    if isempty(x)
        x = own;
    end
end
end
