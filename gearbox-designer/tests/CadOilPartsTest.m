classdef CadOilPartsTest < matlab.unittest.TestCase
    %CADOILPARTSTEST The parts of the oil system (gbd.cad.oil.parts and its builders).
    %
    %   Volumes are checked against hand calculations and against sections of the planned
    %   features added up along the axis. Whether parts run into each other is checked with
    %   points on their skins, held against every part of the gearbox and of the oil system.

    properties (TestParameter)
        code = {'M0', 'M1', 'M2', 'M3', 'M4', 'M1p', 'M2p', 'M4p', 'pt6a_1971', 'M1s', 'M4s', 'pt6a_1971s'}
    end

    methods (Test)
        function testVolumesInClosedForm(tc)
            % jet by hand: bore 1 mm, 2 mm long, then 3 mm wide, in 6 x 10 mm:
            % pi/4 (36 x 10 - 1 x 2 - 9 x 8) = 224.62 mm³
            p = gbd.cad.oil.nozzle('oil_jet_a', 1, 10);
            tc.verifyEqual(p.volume_mm3, 224.6239, 'RelTol', 1e-6);
            tc.verifyEqual(p.mass_kg, p.volume_mm3 * 8.027e-6, 'RelTol', 1e-12);
            % a tube with one square corner: 100 + 100 mm, bent to 2 x 8 = 16 mm:
            % the middle line is 200 - 2 x 16 + pi/2 x 16 = 193.133 mm
            p = gbd.cad.oil.tube('oil_tube_a', [0 0 0; 100 0 0; 100 100 0], 6, 8);
            tc.verifyEqual(p.volume_mm3, pi / 4 * (64 - 36) * 193.13274, 'RelTol', 1e-7);
            % a corner without room for that: the elbow takes what there is
            p = gbd.cad.oil.tube('oil_tube_a', [0 0 0; 20 0 0; 20 20 0; 40 20 0], 6, 8);
            r = p.features(1).args.r;
            tc.verifyLessThan(r, 10.01);
            tc.verifyGreaterThanOrEqual(r, 4);
            tc.verifyEqual(p.volume_mm3, pi / 4 * (64 - 36) * lengthOf(p.features(1).args), 'RelTol', 1e-4);
            % plug and a valve
            tc.verifyEqual(gbd.cad.oil.plug('oil_pin_plug', 18, 4).volume_mm3, pi * 81 * 4, 'RelTol', 1e-12);
            p = gbd.cad.oil.equipment('oil_filter', gbd.cad.oil.envelope('filter'));
            tc.verifyEqual(p.volume_mm3, pi * 35^2 * 120, 'RelTol', 1e-12);
            % the parts of two gearboxes against their sections
            % M1s: the sleeve round the rim of the carrier, the kept plan: the one on a bearing seat
            for code = {'M1', 'M2', 'M1s', 'kept_m601e_seat', 'kept_m601e_thin'}
                for p = gbd.cad.oil.parts(oilCase(tc, code{1}))
                    if any(strcmp(p.kind, {'block', 'sleeve'}))
                        tc.verifyEqual(p.volume_mm3, sliced(p), 'RelTol', 2e-3, p.id);
                    elseif strcmp(p.kind, 'tube')
                        a = p.features(1).args;
                        tc.verifyEqual(p.volume_mm3, pi / 4 * (a.d^2 - p.features(2).args.d^2) * lengthOf(a), ...
                            'RelTol', 1e-4, p.id);
                    end
                end
            end
        end

        function testNozzleBoreIsTheCalculatedOne(tc, code)
            [Y, ~, lube] = oilCase(tc, code);
            Q = gbd.cad.oil.parts(Y);
            jets = Q(strcmp({Q.kind}, 'nozzle'));
            bores = zeros(1, 0);
            for p = jets
                d = p.params(strcmp({p.params.name}, 'd_bore'));
                tc.verifyEqual(d.source, 'calc:gbd.calc.lube.jets');
                s = p.surfaces(strcmp({p.surfaces.id}, 'bore'));
                tc.verifyEqual(s.d, d.value);
                tc.verifyEqual(s.z1 - s.z0, 2 * s.d, 'RelTol', 1e-9);
                bores(end + 1) = d.value; %#ok<AGROW>
                tc.verifyTrue(contains(p.name_tr, gbd.ui.fmt(d.value, 'tr')));
            end
            % the meshes, the hollow input shaft and a bearing without a liner have jets of their
            % own, the others are drilled in the pins and the liners
            J = [Y.branches.jets];
            own = J([J.nozzle]);
            items = lube.items(ismember({lube.items.part}, {own.serves}));
            want = {items.d_side};                                % both sides of a mesh in one
            for b = Y.branches(arrayfun(@(b) ~isempty(b.sleeve) && strcmp(b.sleeve.type, 'rim'), Y.branches))
                % in from the rim of a turning carrier the oil loses rho w² (R² - r²)/2, and the bore
                % that passes the same flow with what is left grows with its fourth root
                for j = b.jets([b.jets.nozzle])
                    p = lube.in.dpjet_kPa;
                    left = p - lube.jet.rho * (b.rpm * pi / 30)^2 * (b.r_feed_mm^2 - norm(j.at(1:2))^2) / 2 * 1e-9;
                    for k = find(strcmp({items.part}, j.serves))
                        want{k} = items(k).d_side * (p / left)^(1 / 4);
                    end
                end
            end
            want = [zeros(1, 0), want{:}];
            tc.verifyEqual(uniquetol(bores, 1e-6), uniquetol(want(want > 0), 1e-6), 'AbsTol', 1e-6);
            tc.verifyEqual(sum([jets.qty]), nnz([J.nozzle]));
        end

        function testEveryTubeCanBeBent(tc, code)
            % CATIA stops at two corners that leave no straight piece between their bends
            Q = gbd.cad.oil.parts(oilCase(tc, code));
            for p = Q(startsWith({Q.id}, 'oil_tube'))
                a = p.features(1).args;
                r = reshape(a.r, [], 1);
                v = diff(a.path);
                L = vecnorm(v, 2, 2);
                u = v ./ L;
                turn = acos(min(max(sum(u(1:end - 1, :) .* u(2:end, :), 2), -1), 1));
                take = [0; r .* tan(turn / 2); 0];
                tc.verifyGreaterThan(min(L - take(1:end - 1) - take(2:end)), 0.3, p.id);
                tc.verifyGreaterThanOrEqual(min([Inf; r]), a.d, p.id);
                tc.verifyGreaterThan(min([Inf; turn]), 1e-3, p.id);
            end
        end

        function testPumpEnvelopeFollowsItsDisplacement(tc)
            [Y, ~, lube] = oilCase(tc, 'M1');
            E = Y.pump;
            tc.verifyEqual(E.V_d, lube.V_d * [1 1.25 1.25], 'RelTol', 1e-12);
            % by hand: the ring between tip and root circle of one gear, a turn of both
            ring = pi / 4 * ((E.z + 2)^2 - (E.z - 2)^2) * E.m^2 * E.b;
            tc.verifyEqual(ring / 1000, E.V_d, 'RelTol', 1e-12);
            tc.verifyLessThanOrEqual(E.b, 8 * E.m);
            tc.verifyEqual(E.L, sum(E.b) + 32, 'RelTol', 1e-12);
            tc.verifyEqual(E.D, (2 * E.z + 2) * E.m + 16);
            big = lube;
            big.V_d = 20 * lube.V_d;
            F = gbd.cad.oil.envelope('pump', big);
            tc.verifyGreaterThan([F.D, F.L], [E.D, E.L]);
            % torque of both pumps at their speed: P = T w; the shaft at 100 MPa with 4 T
            tc.verifyEqual(E.T_Nm, lube.P_pumps * 1e3 / (6000 * pi / 30), 'RelTol', 1e-12);
            tc.verifyGreaterThanOrEqual(E.spline_d, (16 * 4 * E.T_Nm * 1e3 / (100 * pi))^(1 / 3));
            % a unit of its own on the accessory gearbox: flange, splined end and its lines
            p = gbd.cad.oil.equipment('oil_pump', E);
            tc.verifyTrue(all(ismember({'mount', 'spline', 'suction', 'pressure', 'scavenge_rear', ...
                'scavenge_front', 'return'}, {p.surfaces.id})));
            tc.verifyEqual(p.volume_mm3, sliced(p), 'RelTol', 2e-3);
            unit = Y.equipment(strcmp({Y.equipment.kind}, 'pump'));
            tc.verifyFalse(unit.mounted);
            tc.verifyTrue(all(ismember({'suction', 'pressure', 'scavenge_rear', 'scavenge_front', 'return'}, {Y.lines.id})));
        end

        function testSleeveVolumeByHand(tc)
            % CATIA measures a part to one part in 100 000. By hand: the turned part, less the drilling along
            % the axis (radius r), less the one across it from there to the bottom of the groove, plus the
            % (4/3) r³ both take away, less the drain between two cylinders. The groove is narrower than the
            % drilling, which goes one millimetre past its bottom: beside the groove it cuts steel there too.
            % A sleeve of aluminium has its groove in a ring of steel: there the drilling only leaves the metal
            for code = {'M1', 'M4'}
                Q = gbd.cad.oil.parts(oilCase(tc, code{1}));
                p = Q(strcmp({Q.id}, 'oil_sleeve'));
                ring = Q(strcmp({Q.id}, 'oil_sleeve_ring'));
                f = p.features;
                q = vertcat(f(1).args.profile.p);
                q = q(1:2:end, :);                                 % the corners of the section, Pappus's rule
                n = q([2:end, 1], :);
                V = abs(sum((q(:, 1).^2 + q(:, 1) .* n(:, 1) + n(:, 1).^2) .* (n(:, 2) - q(:, 2)))) * pi / 3;
                [r, x, zg] = deal(f(3).args.d / 2, f(3).args.from(1), f(3).args.from(3));
                if isempty(ring)
                    w = p.params(strcmp({p.params.name}, 'groove_w')).value;
                    R = p.surfaces(strcmp({p.surfaces.id}, 'groove')).d / 2;
                    tc.assertLessThan(w, 2 * r);
                else
                    [w, R] = deal(2 * r, p.surfaces(strcmp({p.surfaces.id}, 'ring_seat')).d / 2);
                end
                across = @(z0, to) 4 * integral2(@(z, y) x - to(y), z0, r, 0, @(z) sqrt(r^2 - z.^2), 'AbsTol', 1e-6);
                beside = across(w / 2, @(y) 0 * y + R - 1) - across(w / 2, @(y) sqrt(R^2 - y.^2));
                V = V - pi * r^2 * abs(f(2).args.from(3) - zg) - across(0, @(y) sqrt(R^2 - y.^2)) - beside + 4 / 3 * r^3;
                s = f(4).args.d / 2;
                wall = [norm(f(4).args.from(1:2)) + 1, norm(f(4).args.to(1:2)) - 1];
                hole = @(c) 4 * integral(@(y) sqrt(s^2 - y.^2) .* sqrt(c^2 - y.^2), 0, s, 'RelTol', 1e-10);
                tc.verifyEqual(p.volume_mm3, V - hole(wall(2)) + hole(wall(1)), 'RelTol', 1e-7, code{1});
                if isempty(ring)
                    tc.verifyGreaterThan(beside, 5);
                end
                tc.verifyEqual(p.mass_kg, p.volume_mm3 * gbd.cad.material(p.material).rho, 'RelTol', 1e-12);
            end
        end

        function testRingOfSteelStaysInItsSleeve(tc)
            % a sleeve of aluminium has a ring of steel where the piston rings of the carrier run. By the equations
            % of Lamé: the ring stays tight at the hottest and does not overload the sleeve in the cold, the gap to
            % the hub is there in the cold too. The sleeves weigh less than 0.6 of those of steel this design had before
            [ST, AL] = deal(gbd.therm.elastic('carb_steel'), gbd.mat.physics('6061'));
            alpha = [gbd.therm.material('carb_steel').alpha, AL.alpha];
            size_ = @(id) gbd.cad.oil.size(id);
            % of steel, with the walls the app gave them on 25 December 2026 [kg]
            before = struct('M1', 5.280, 'M2', 11.434, 'M4', 5.400, 'kept_ct7_9', 19.923, 'kept_twd10b', 7.318, ...
                'kept_study_t700', 8.869);
            for code = reshape(fieldnames(before), 1, [])
                Y = oilCase(tc, code{1});
                seen = 0;
                Q = gbd.cad.oil.parts(Y);
                for b = Y.branches([Y.branches.rotating])
                    S = b.sleeve;
                    if isempty(S.ring)
                        continue
                    end
                    seen = seen + 1;
                    tag = regexprep(b.id, '^carrier', '');
                    body = Q(strcmp({Q.id}, ['oil_sleeve' tag]));
                    ring = Q(strcmp({Q.id}, ['oil_sleeve_ring' tag]));
                    tc.assertNumElements([body, ring], 2, code{1});
                    tc.verifyEqual({body.grade, body.material, ring.material}, {'6061', 'al6061', 'carb_steel'});
                    d = 2 * min(S.ring.profile(:, 1));                    % the bore, the joint, the outside of the wall
                    D = 2 * max(S.ring.profile(:, 1));
                    out = 2 * max(S.profile(:, 1));
                    of = @(name) ring.params(strcmp({ring.params.name}, name)).value;
                    fit = [of('fit_least'), of('fit_most')];
                    soft = ((D^2 + d^2) / (D^2 - d^2) - ST.nu) / ST.E + ((out^2 + D^2) / (out^2 - D^2) + AL.nu) / AL.E;
                    p = @(I) I / 1e3 / D / soft;                          % the pressure of an interference [µm]
                    at = @(I, T) I + 1e3 * D * (alpha(1) - alpha(2)) * (T - 20);
                    hot = at(fit(1), gbd.cad.rule('liner_T_hot'));
                    cold = at(fit(2), gbd.cad.rule('liner_T_cold'));
                    tc.verifyGreaterThan(hot, 0, code{1});
                    tc.verifyLessThan(2 * p(cold) * out^2 / (out^2 - D^2), AL.limit, code{1});       % Tresca at the seat
                    edge = 2 * (S.r_axial - S.d_axial / 2);               % the hole along the sleeve: 3 times the hoop stress
                    hoop = @(x) p(cold) * D^2 / (out^2 - D^2) * (1 + out^2 / x^2);
                    tc.verifyLessThan(3 * hoop(edge), 276, code{1});       % the yield strength of 6061-T6
                    loss = (p(cold) - p(fit(2))) * d * D^2 / (D^2 - d^2) / ST.E;                       % of the radius
                    tc.verifyGreaterThan(loss, 0);
                    tc.verifyEqual(S.r_groove(2) - S.r_feed, size_('sleeve_gap') + loss, 'AbsTol', 3e-3, code{1});
                    % the way of the oil lies in metal, 5 mm of aluminium and 2.5 mm of steel at the least
                    tc.verifyGreaterThanOrEqual(S.r_axial - S.d_axial / 2 - D / 2, gbd.cad.rule('housing_wall') - 1e-9);
                    tc.verifyGreaterThanOrEqual(D / 2 - S.r_groove(1), size_('steel_land') - 1e-9);
                end
                tc.verifyGreaterThan(seen, 0, code{1});
                tc.verifyLessThan(sum([Q(strcmp({Q.kind}, 'sleeve')).mass_kg]), 0.6 * before.(code{1}), code{1});
            end
        end

        function testTankHoldsItsVolume(tc, code)
            [Y, ~, lube] = oilCase(tc, code);
            Q = gbd.cad.oil.parts(Y);
            p = Q(strcmp({Q.id}, 'oil_tank'));
            tc.verifyEqual(p.volume_mm3, lube.V_tank * 1e6, 'RelTol', 1e-9);
            tc.verifyFalse(Y.equipment(strcmp({Y.equipment.kind}, 'tank')).mounted);
        end

        function testEnvelopesAreMarked(tc)
            Q = gbd.cad.oil.parts(oilCase(tc, 'M1'));
            for p = Q
                bought = strcmp(p.kind, 'equipment');
                envelope = bought && ~startsWith(p.id, 'oil_clamp');     % a clamp has the sizes of its maker
                tc.verifyEqual(p.representative, envelope, p.id);
                tc.verifyEqual(p.make_buy, pick(bought, 'buy', 'make'), p.id);
                tc.verifyEqual(endsWith(p.name_tr, '(zarf ölçüsü)'), envelope, p.id);
                tc.verifyEqual(endsWith(p.name_en, '(envelope size)'), envelope, p.id);
                tc.verifyEqual(isnan(p.mass_kg), envelope, p.id);
                tc.verifyEqual(p.group, 5);
            end
            tc.verifyTrue(all(ismember({'oil_filter', 'oil_regulator', 'oil_thermostat', 'oil_sample', 'oil_chip', ...
                'oil_drain', 'oil_breather', 'oil_pump', 'oil_tank'}, {Q.id})));
        end

        function testNamesInBothLanguages(tc, code)
            Q = gbd.cad.oil.parts(oilCase(tc, code));
            tc.verifyEqual(numel(unique({Q.id})), numel(Q));
            for p = Q
                tc.verifyNotEmpty(p.name_tr, p.id);
                tc.verifyNotEmpty(p.name_en, p.id);
                tc.verifyNotEqual(p.name_tr, p.name_en, p.id);
                tc.verifyFalse(contains([p.name_tr p.name_en], {'%', 'cad'}), p.id);
                tc.verifyEqual(p.qty, numel(p.instances), p.id);
                tc.verifyTrue(all(ismember({'AXIS_Z', 'REF_A'}, {p.refs.name})), p.id);
                tc.verifyGreaterThan(p.volume_mm3, 0, p.id);
                tc.verifyFalse(any(cellfun(@isempty, {p.params.source})), p.id);
                tc.verifyTrue(all(cellfun(@(v) isfinite(v), {p.params.value})), p.id);
                if ~strcmp(p.kind, 'equipment')
                    tc.verifyEqual(gbd.cad.material(p.material).id, p.material);
                    tc.verifyGreaterThan(p.mass_kg, 0, p.id);
                end
                for i = p.instances
                    tc.verifyEqual(i.R.' * i.R, eye(3), 'AbsTol', 1e-12);
                    tc.verifyEqual(det(i.R), 1, 'AbsTol', 1e-12);
                end
            end
            names = [Q.instances];
            tc.verifyEqual(numel(unique({names.name})), numel(names));
        end

        function testOlderKindsAreUnchanged(tc)
            fields = {'id', 'kind', 'name_tr', 'name_en', 'group', 'make_buy', 'material', 'grade', 'qty', 'profile', 'params', ...
                'features', 'volume_mm3', 'refs', 'bearing', 'representative', 'fill', 'mass_kg', 'mass_model_kg', ...
                'gear', 'surfaces', 'instances', 'partNo', 'file', 'findings'};
            for kind = {'gear', 'ring', 'shaft', 'pin', 'carrier', 'housing', 'bearing', 'nozzle', 'tube', 'block', ...
                    'sleeve', 'liner', 'spacer', 'retainer', 'plug', 'equipment'}
                p = gbd.cad.newPart('sun1', kind{1});
                tc.verifyEqual(sort(fieldnames(p)), sort(fields.'), kind{1});
                tc.verifyEqual({p.kind, p.name_tr, p.name_en}, {kind{1}, 'Güneş dişli (1. kademe)', 'Sun gear (stage 1)'});
            end
            tc.verifyError(@() gbd.cad.newPart('sun', 'nail'), 'gbd:cad:kind');
        end

        function testNothingRunsIntoAnything(tc, code)
            [Y, P] = oilCase(tc, code);
            Q = gbd.cad.oil.parts(Y);
            IN = 0.02;                                     % mm under a skin counts as inside
            skins = cell(1, 0);
            for p = Q
                X0 = oilPoints(p, 2);
                for i = p.instances
                    skins{end + 1} = X0 * i.R.' + i.t; %#ok<AGROW>
                end
            end
            boxes = cellfun(@(X) [min(X), max(X)], skins, 'UniformOutput', false);
            n = 0;
            for p = Q
                for i = p.instances
                    n = n + 1;
                    X = skins{n};
                    box = boxes{n};
                    % the gearbox: nothing but the housing may be touched, and that only where a
                    % drilling or the hole of a tube is planned
                    for q = P.parts
                        for k = q.instances
                            if apart(box, boxOf(q, k), 1)
                                continue
                            end
                            on = partHolds(q, (X - k.t) * k.R, IN);
                            if strcmp(q.kind, 'housing') || strcmp(q.kind, 'carrier')
                                on = on & ~planned(X, Y, q.id);
                            end
                            tc.verifyEqual(nnz(on), 0, sprintf('%s in %s', i.name, k.name));
                        end
                    end
                    % the oil system itself
                    m = 0;
                    for q = Q
                        for k = q.instances
                            m = m + 1;
                            if m == n || apart(box, boxes{m}, 1)
                                continue
                            end
                            on = partHolds(q, (X - k.t) * k.R, IN);
                            tc.verifyEqual(nnz(on), 0, sprintf('%s in %s', i.name, k.name));
                        end
                    end
                end
            end
        end
    end
end

% ---------------------------------------------------------------- helpers

function v = pick(tf, a, b)
v = b;
if tf
    v = a;
end
end

function L = lengthOf(a)
% The length of the middle line of a tube, added up point by point.
X = oilLine(a.path, a.r, 0.05);
L = sum(vecnorm(diff(X), 2, 2));
end

function V = sliced(p)
% The volume of a turned part or a bar with drillings, from its sections across Z.
box = p.features(1).args;
if isfield(box, 'profile')
    z = cat(1, box.profile.p);
    z = unique(round(z(:, 2), 9));
else
    z = [box.z0; box.z1];
end
for f = p.features(2:end)
    if strcmp(f.type, 'Drill')
        r = f.args.d / 2 * (abs(f.args.from(3) - f.args.to(3)) < 1e-9);
        m = [f.args.from(3); f.args.to(3)];
        z = [z; m; m(1) + r * cosd(0:6:180).']; %#ok<AGROW>
    else
        z = [z; f.args.z0; f.args.z1]; %#ok<AGROW>
    end
end
z = uniquetol(z, 1e-9);
V = 0;
for k = 1:numel(z) - 1
    % Simpson's rule on the section
    A = [section(p, z(k) + 1e-6), section(p, (z(k) + z(k + 1)) / 2), section(p, z(k + 1) - 1e-6)];
    V = V + (z(k + 1) - z(k)) * (A(1) + 4 * A(2) + A(3)) / 6;
end
end

function A = section(p, z)
t = (0:2:358).';
disc = @(c, r) polyshape(c(1) + r * sqrt(pi / (180 * sind(1) * cosd(1))) * cosd(t), ...
    c(2) + r * sqrt(pi / (180 * sind(1) * cosd(1))) * sind(t));         % of the area of the circle
a = p.features(1).args;
if isfield(a, 'profile')
    r = zeros(1, 0);
    for e = a.profile
        if min(e.p(:, 2)) < z && max(e.p(:, 2)) > z
            r(end + 1) = e.p(1, 1) + (z - e.p(1, 2)) / diff(e.p(:, 2)) * diff(e.p(:, 1)); %#ok<AGROW>
        end
    end
    r = sort(r);
    S = polyshape();
    for k = 1:2:numel(r)
        ring = disc([0 0], r(k + 1));
        if r(k) > 0
            ring = subtract(ring, disc([0 0], r(k)));
        end
        S = union(S, ring);
    end
else
    q = cat(3, a.outline.p);
    S = polyshape(squeeze(q(1, :, :)).');
end
for f = p.features(2:end)
    a = f.args;
    if strcmp(f.type, 'Pocket')
        if z > a.z0 && z < a.z1
            S = subtract(S, disc(a.circles(1:2), a.circles(3) / 2));
        end
    elseif abs(a.from(3) - a.to(3)) > 1e-9
        if z > min(a.from(3), a.to(3)) && z < max(a.from(3), a.to(3))
            S = subtract(S, disc(a.from(1:2), a.d / 2));
        end
    elseif abs(z - a.from(3)) < a.d / 2
        h = sqrt(a.d^2 / 4 - (z - a.from(3))^2);
        u = (a.to(1:2) - a.from(1:2)) / norm(a.to(1:2) - a.from(1:2));
        n = [-u(2), u(1)];
        S = subtract(S, polyshape([a.from(1:2) + h * n; a.to(1:2) + h * n; a.to(1:2) - h * n; a.from(1:2) - h * n]));
    end
end
A = area(S);
end

function on = planned(X, Y, id)
% Points in a drilling that is planned in the part id: a tube through its hole, a jet in its
% seat.
on = false(size(X, 1), 1);
for b = Y.branches
    for q = b.drills(strcmp({b.drills.in}, id))
        u = q.to - q.from;
        L = norm(u);
        s = (X - q.from) * u.' / L;
        r = vecnorm(X - q.from - s * u / L, 2, 2);
        on = on | (s > -0.05 & s < L + 0.05 & r < q.d_mm / 2 + 0.05);
    end
end
end

function box = boxOf(p, k)
% A box round an instance of a part of the gearbox, whatever its turn about Z.
b = gbd.cad.partBox(p);
r = max(hypot(b([1 4 1 4]), b([2 2 5 5])));
box = [k.t - [r r 0] + [0 0 b(3)], k.t + [r r b(6)]];
end

function tf = apart(a, b, by)
tf = any(a(1:3) > b(4:6) + by | b(1:3) > a(4:6) + by);
end
