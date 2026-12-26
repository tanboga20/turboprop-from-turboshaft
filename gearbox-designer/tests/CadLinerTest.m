classdef CadLinerTest < matlab.unittest.TestCase
    %CADLINERTEST The steel liners of the bearing seats (gbd.cad.plan.linerSeat, linerSize) and
    %   the rings between the inner rings, in the part plan of every architecture.
    %
    %   Pressures and stresses are held against the thick cylinder written out here, sizes
    %   against the bearings of the plan.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (Test)
        function testEverySeatHasItsLiner(tc, arch)
            P = plan(arch);
            liners = P.parts(strcmp({P.parts.kind}, 'liner'));
            tc.verifyNotEmpty(liners);
            for b = P.parts(startsWith({P.parts.id}, 'brg_'))
                for i = b.instances
                    n = 0;
                    for p = liners
                        for s = p.surfaces(ismember({p.surfaces.type}, {'bearing_seat_housing', 'ring_gap'}))
                            free = strcmp(s.type, 'ring_gap');      % the bore round a ring that stands free
                            for j = p.instances
                                z = j.t(3) + [s.z0, s.z1];
                                n = n + (norm(j.t(1:2) - i.t(1:2)) < 1e-6 && free == endsWith(b.id, '_qj') ...
                                    && abs(s.d - 2 * free * gbd.cad.plan.ringGap('qj') - b.bearing.D) < 1e-9 ...
                                    && max(abs(z - i.t(3) - [0, b.bearing.B])) < 1e-9);
                            end
                        end
                    end
                    % a gear that leaves too little beside the bearing: it sits in the housing itself, and
                    % the app says so
                    bare = leftBeside(P, b, i) < gbd.cad.rule('liner_t_min');
                    tc.verifyEqual(n, double(~bare), i.name);
                    if bare
                        tc.verifyTrue(any(strcmp({b.findings.code}, 'liner_left_out')), i.name);
                    end
                end
            end
            % each liner fills one hole of the housing part it sits on
            for p = liners
                h = P.parts(strcmp({P.parts.id}, P.layout.seats(strcmp({P.layout.seats.part}, p.id)).on));
                tc.verifyEqual(h.kind, 'housing', p.id);
                s = h.surfaces(strcmp({h.surfaces.type}, 'bearing_seat_housing'));
                for j = p.instances
                    on = arrayfun(@(q) norm(q.center - j.t(1:2)) < 1e-6 && abs(q.d - of(p, 'D_out')) < 1e-9 ...
                        && q.z0 <= j.t(3) + 1e-6 && q.z1 >= j.t(3) + of(p, 'L') - 1e-6, s);
                    tc.verifyEqual(nnz(on), 1, j.name);
                end
                tc.verifyEqual(p.volume_mm3 * 7.85e-6, p.mass_kg, 'RelTol', 1e-9);
                tc.verifyEqual(p.volume_mm3, counted(p), 'RelTol', 4e-3, p.id);
                fit = P.layout.liners(strcmp({P.layout.liners.part}, p.id)).fit_um;
                tc.verifyEqual(of(p, 'fit_lo'), fit(1), 'AbsTol', 1e-9, p.id);
                % what the holes of the pins take: a bore through a wall that is curved
                [A, rc] = gbd.cad.profileArea(p.profile);
                holes = p.features(startsWith({p.features.name}, 'PinHole_'));
                took = 0;
                for f = holes
                    r = f.args.d / 2;
                    k = extractAfter(f.name, 'PinHole_');
                    [Ro, Ri] = deal(of(p, 'D_out') / 2, of(p, ['seat_d_' k]) / 2);
                    took = took + integral(@(x) 2 * sqrt(r^2 - x.^2) .* (sqrt(Ro^2 - x.^2) - sqrt(Ri^2 - x.^2)), -r, r);
                end
                tc.verifyEqual(2 * pi * rc * A - p.volume_mm3, took, 'RelTol', 1e-4, p.id);
            end
        end

        function testTheFourPointBearingStandsFreeInItsLiner(tc, arch)
            % SKF: a gap of 1 to 2 mm round the outer ring; the rollers fill their bores
            P = plan(arch);
            free = 0;
            for p = P.parts(strcmp({P.parts.kind}, 'liner'))
                for s = p.surfaces(startsWith({p.surfaces.id}, 'seat_'))
                    k = extractAfter(s.id, 'seat_');
                    z = p.instances(1).t(3) + [s.z0, s.z1];
                    in = P.parts(arrayfun(@(b) startsWith(b.id, 'brg_') && any(arrayfun(@(i) ...
                        norm(i.t(1:2) - p.instances(1).t(1:2)) < 1e-6 && abs(i.t(3) - z(1)) < 1e-6 ...
                        && abs(i.t(3) + b.bearing.B - z(2)) < 1e-6, b.instances)), P.parts));
                    tc.assertNumElements(in, 1, [p.id '/' s.id]);
                    room = (s.d - in.bearing.D) / 2;
                    tc.verifyEqual(of(p, ['gap_' k]), room, 'AbsTol', 1e-9);
                    if endsWith(in.id, '_qj')
                        free = free + 1;
                        tc.verifyEqual({s.type, room}, {'ring_gap', 1}, p.id);
                    else
                        tc.verifyEqual({s.type, abs(room) < 1e-9}, {'bearing_seat_housing', true}, p.id);
                    end
                    tc.verifyGreaterThanOrEqual((of(p, 'D_out') - s.d) / 2, gbd.cad.rule('liner_t_min') - 1e-9, p.id);
                end
            end
            tc.verifyEqual(free, nnz(endsWith({P.parts.id}, '_qj')));
            tc.verifyGreaterThan(free, 0);
        end

        function testAFreeRingDoesNotPressOnItsLiner(tc)
            cast = gbd.mat.physics('A357');
            cast.T_seat = [60 130 90 110 20 80 25 90];             % a cold start that heats the ring first
            fitted = gbd.cad.plan.linerSize(132, 5, [], cast, [60 130]);
            free = gbd.cad.plan.linerSize(132, 5, [], cast, [60 130 1]);
            none = gbd.cad.plan.linerSize(132, 5, [], rmfield(cast, 'T_seat'));
            tc.verifyLessThan(free.sigma, fitted.sigma);
            tc.verifyEqual(free.T(1), 110);                        % but its seat is as hot as the other
            tc.verifyLessThanOrEqual(free.sigma, none.limit);
        end

        function testRollersStayWhereTheCalculationHasThem(tc, arch)
            P = plan(arch);
            Q = gbd.cad.partPlan(designCase(arch), struct('liners', false));
            tc.verifyEqual([P.layout.spans.cad_mm], [P.layout.spans.design_mm], 'AbsTol', 1e-9);
            for q = Q.parts(contains({Q.parts.id}, '_roller') & startsWith({Q.parts.id}, 'brg_'))
                p = P.parts(strcmp({P.parts.id}, q.id));
                tc.verifyEqual(vertcat(p.instances.t), vertcat(q.instances.t), 'AbsTol', 1e-9, q.id);
            end
        end

        function testPlanWithoutLinersHasNone(tc, arch)
            Q = gbd.cad.partPlan(designCase(arch), struct('liners', false));
            tc.verifyFalse(any(ismember({Q.parts.kind}, {'liner', 'retainer'})));
            tc.verifyTrue(all(cellfun(@isempty, regexp({Q.parts.id}, '^spacer_[a-z]+$'))));     % no ring between two bearings
            tc.verifyEmpty(Q.layout.liners);
            for h = Q.parts(strcmp({Q.parts.kind}, 'housing'))
                for s = h.surfaces(strcmp({h.surfaces.type}, 'bearing_seat_housing'))
                    D = arrayfun(@(b) b.bearing.D, Q.parts(startsWith({Q.parts.id}, 'brg_')));
                    tc.verifyLessThan(min(abs(D - s.d)), 1e-9);
                end
            end
        end

        function testNoClashWithTheLiners(tc, arch)
            C = cadClashes(plan(arch));
            tc.verifyEmpty(C, sprintf('%s ', C.a, C.b));
        end

        function testTheShoulderHoldsTheOuterRingsAndClearsWhatTurns(tc, arch)
            P = plan(arch);
            for p = P.parts(strcmp({P.parts.kind}, 'liner'))
                X = zeros(0, 3);
                q = vertcat(p.profile.p);
                for b = P.parts(startsWith({P.parts.id}, 'brg_'))
                    for i = b.instances
                        z = p.instances(1).t(3) + [of(p, 'flange_z0'), of(p, 'flange_z1')];
                        beside = norm(i.t(1:2) - p.instances(1).t(1:2)) < 1e-6 ...
                            && (abs(i.t(3) - z(2)) < 1e-6 || abs(i.t(3) + b.bearing.B - z(1)) < 1e-6);
                        if ~beside
                            continue
                        end
                        X(end + 1, :) = [b.bearing.d, b.bearing.D, 1]; %#ok<AGROW>
                        % it touches the ring on the rim only, no lower than a housing shoulder may reach
                        face = z(2 - (abs(i.t(3) - z(2)) > 1e-6)) - p.instances(1).t(3);
                        r = q(abs(q(:, 2) - face) < 1e-6, 1);
                        rim = min(r(r > of(p, 'd_i') / 2 + 1e-6));
                        tc.verifyGreaterThanOrEqual(2 * rim, b.bearing.D - 0.175 * (b.bearing.D - b.bearing.d), p.id);
                        tc.verifyLessThan(rim, b.bearing.D / 2 - 1, p.id);
                    end
                end
                tc.verifyNotEmpty(X, p.id);
                if of(p, 'd_i') > 0
                    % two millimetres to a shaft shoulder of d + (D - d)/4
                    tc.verifyGreaterThanOrEqual(of(p, 'd_i') / 2 - max(X(:, 1) + 0.25 * (X(:, 2) - X(:, 1))) / 2, 2 - 1e-9, p.id);
                end
            end
            % a pin for every ring, in the liner beside it: it reaches into the slot, which cuts the
            % edge of the ring at 45°, and leaves its bottom free
            n = 0;
            for p = P.parts(strcmp({P.parts.kind}, 'liner'))
                for k = find(ismember({'d_pin_1', 'd_pin_2'}, {p.params.name}))
                    at = @(name) of(p, sprintf('%s_%d', name, k));
                    [gap, wall] = deal(at('gap'), (of(p, 'D_out') - at('seat_d')) / 2);
                    slot = gbd.cad.plan.ringSlot(at('seat_d') - 2 * gap, wall, gap);
                    s = min(abs(at('z_pin') - [of(p, 'flange_z0'), of(p, 'flange_z1')]));   % from the face of the ring
                    tc.verifyGreaterThanOrEqual(s - at('d_pin') / 2, 0.3 - 1e-9, p.id);
                    depth = slot.height - s - at('d_pin') / 2;          % of the slot at the far side of the pin
                    reach = at('L_pin') - wall - gap;                   % into the ring, past the room round it
                    tc.verifyGreaterThanOrEqual(reach, 0.5 - 1e-9, p.id);
                    tc.verifyLessThanOrEqual(reach, depth - 0.3 + 1e-9, p.id);
                    tc.verifyLessThan(at('d_pin'), slot.width, p.id);
                    tc.verifyTrue(any(gbd.cad.plan.pinLengths(at('d_pin')) == at('L_pin')), p.id);    % one that is sold
                    n = n + p.qty;
                end
            end
            pins = P.layout.hardware(startsWith({P.layout.hardware.id}, 'slot_pin'));
            brg = P.parts(startsWith({P.parts.id}, 'brg_'));
            bare = arrayfun(@(b) sum(arrayfun(@(i) leftBeside(P, b, i) < gbd.cad.rule('liner_t_min'), b.instances)), brg);
            tc.verifyEqual([sum([pins.qty]), n], [1 1] * (sum([brg.qty]) - sum(bare)));
        end

        function testLinerHoldsWhenHotAndSparesTheHousingWhenCold(tc, arch)
            P = plan(arch);
            for s = P.layout.liners
                tc.verifyTrue(s.ok, s.part);
                tc.verifyEqual(s.hole, 'H7');
                [up, low] = gbd.std.iso286.limits(s.D_mm, s.shaft);
                [UP, ~] = gbd.std.iso286.limits(s.D_mm, 'H7');
                tc.verifyEqual(s.fit_um, [low - UP, up], 'AbsTol', 1e-9, s.part);
                % by hand: the steel grows 11.9e-6, the aluminium 21.5e-6 a kelvin
                D = s.D_mm;
                tc.verifyEqual(s.hold_um, s.fit_um(1) - 5 - 1e3 * D * (21.5e-6 - 11.9e-6) * 100, 'AbsTol', 1e-6, s.part);
                tc.verifyGreaterThanOrEqual(s.hold_um, 12.7, s.part);
                e = gbd.cad.plan.linerSize(D - 2 * s.t_mm, 5, s.t_mm);               % the same without bearings in it
                [p, sigma] = cold(D, s.t_mm, e.fit(2));
                tc.verifyEqual([e.p_cold, e.sigma], [p, sigma], 'RelTol', 1e-9, s.part);
                [p, sigma] = cold(D, s.t_mm, s.fit_um(2));                           % their rings press on it too
                tc.verifyGreaterThanOrEqual([s.p_cold_MPa, s.sigma_MPa], [p, sigma] * (1 - 1e-9), s.part);
                tc.verifyLessThanOrEqual(s.sigma_MPa, 192, s.part);
                tc.verifyTrue(s.t_mm == 5 || strcmp(arch, 'M3') && s.t_mm >= 2.5, s.part);
                tc.verifyGreaterThan(s.ring_gap_um, 0);                              % why the ring is pinned
            end
            % the largest axial load of the four-point bearings goes into the fit of their liners
            D = gbd.arch.parts(designCase(arch));
            ball = P.parts(endsWith({P.parts.id}, '_qj'));
            L = P.layout.liners;
            for q = ball
                key = [strrep(extractBetween(q.id, 'brg_', '_qj'), 'pinion', 'inp') '_QJ'];
                tc.verifyEqual(max([L(startsWith({L.part}, strrep(erase(q.id, '_qj'), 'brg_', 'liner_'))).push_kN]), ...
                    abs(D.bearings(strcmp({D.bearings.key}, strjoin(string(key), ''))).P0) / 1e3, 'AbsTol', 1e-9, q.id);
            end
            tc.verifyFalse(any(strcmp({P.findings.code}, 'liner_thrust')));
        end

        function testAHotDesignChoosesForItsOwnSeats(tc)
            % the housing of a hot design lets go of a liner chosen for 120 °C: its own temperatures count
            [cold, hot] = deal(gbd.mat.physics('A357'));
            hot.T_seat = [165 180];
            [a, b] = deal(gbd.cad.plan.linerSize(130, 5, [], cold), gbd.cad.plan.linerSize(130, 5, [], hot));
            tc.verifyEqual([a.T(1), b.T(1), b.T(2)], [120 180 -40]);
            tc.verifyTrue(a.ok && b.ok);
            left = @(s, T) s.fit(1) - 5 - 1e3 * s.D_out * (21.5e-6 - 11.9e-6) * (T - 20);
            tc.verifyLessThan(left(a, 180), 0);
            tc.verifyEqual(b.hold, left(b, 180), 'AbsTol', 1e-6);
            tc.verifyGreaterThanOrEqual(b.hold, 12.7);
            tc.verifyGreaterThan(b.sigma, a.sigma);
            tc.verifyLessThanOrEqual(b.sigma, hot.limit);
            % a casting that takes only the fit for the middle temperature gets that one
            hot.T_seat = [120 200];
            hot.limit = a.sigma + 1;
            s = gbd.cad.plan.linerSize(130, 5, [], hot);
            tc.verifyTrue(s.ok);
            tc.verifyEqual({s.T(1), s.shaft, s.t}, {120, a.shaft, a.t});
            hot.T_seat = [200 200];
            tc.verifyFalse(gbd.cad.plan.linerSize(130, 5, [], hot).ok);
        end

        function testARingAheadOfTheHousingCounts(tc)
            % in a cold start the ring warms up before the housing and presses on the liner from inside
            cast = gbd.mat.physics('A357');
            cast.T_seat = [65 130 150 150 -40 -40 -40 -40; 80 150 200 200 -40 90 -40 90];   % the second is no bearing of it
            a = gbd.cad.plan.linerSize(130, 5, [], cast, [65 130]);
            cast.T_seat(1, [6 8]) = -15;
            b = gbd.cad.plan.linerSize(130, 5, [], cast, [65 130]);
            tc.verifyTrue(a.ok && b.ok);
            tc.verifyEqual(a.sigma, stress(a, 0), 'RelTol', 1e-9);
            tc.verifyEqual(b.sigma, stress(b, 25), 'RelTol', 1e-9);
            tc.verifyGreaterThan(stress(a, 25), stress(a, 0) + 1);
            tc.verifyLessThanOrEqual(stress(b, 25), 192);
            tc.verifyGreaterThanOrEqual(b.hold, 12.7);
            cast.T_seat = [64 128 140 150 -40 -15 -40 -15; 200 300 130 140 -40 -40 -40 -40];   % neither: all temperatures, not their rings
            tc.verifyEqual(gbd.cad.plan.linerSize(130, 5, [], cast, [65 130]), b);

            function sigma = stress(s, K)
                % of the housing at -40 °C, with a ring warmer by K
                steel = gbd.therm.elastic('carb_steel');
                steel.alpha = gbd.therm.material('carb_steel').alpha;
                seat = struct('outer', gbd.calc.fits.interference(130, 'outside', 'H7', 'P5'), 'D_out', s.D_out + 10, ...
                    'housing', cast, 'liner', struct('D', s.D_out, 'fit', s.fit, 'mat', steel));
                T = struct('inner', K - 40, 'outer', K - 40, 'liner', -40, 'housing', -40);
                sigma = max(gbd.therm.play(struct('type', 'roller', 'd', 65, 'D', 130), T, seat).boss.eq_outer, [], 'all');
            end
        end

        function testTheHandbookSaysHowTightItStays(tc)
            % 0.0005 in at the hottest (AMCP 706-201, p. 7-3), named where the app lists its numbers;
            % the cold start is the app's own and names the colder one of the handbook
            T = gbd.cad.rule();
            tc.verifyEqual(gbd.cad.rule('liner_hold'), 0.0005 * 25.4e3, 'AbsTol', 1e-9);
            tc.verifyEqual(gbd.cad.rule('liner_T_cold'), -40);
            for x = [string({'liner_hold', 'liner_T_cold'}); string({'12', '54'})]
                row = T(strcmp(T.id, x(1)), :);
                tc.verifyTrue(all(contains([row.source_tr, row.source_en], 'AMCP 706-201')), x(1));
                tc.verifyTrue(all(contains([row.source_tr, row.source_en], x(2))), x(1));
                tc.verifyNotEmpty(char(row.source_url), x(1));
            end
        end

        function testLooserFitWouldNotHold(tc)
            % the class before the one that is taken gets loose, a wall that is too thin on its own is said
            s = gbd.cad.plan.linerSize(140, 5);
            [~, low] = gbd.std.iso286.limits(150, 'u6');
            [UP, ~] = gbd.std.iso286.limits(150, 'H7');
            tc.verifyEqual(s.shaft, 'v6');
            tc.verifyLessThan(low - UP - 5 - 1e3 * 150 * 9.6e-6 * 100, 12.7);
            % a thinner liner loses less when hot and spares the housing when cold
            [a, b] = deal(gbd.cad.plan.linerSize(100, 5, 5), gbd.cad.plan.linerSize(100, 5, 3));
            tc.verifyEqual(a.shaft, b.shaft);
            tc.verifyTrue(b.hold > a.hold && b.sigma < a.sigma);
            s = gbd.cad.plan.linerSize(22, 5, 5);          % on so small a ring the classes are too coarse
            tc.verifyFalse(s.ok);
            tc.verifyTrue(s.hold < 12.7 || s.sigma > 192);
            f = gbd.cad.plan.finding('liner_loose', {'a', 'a'}, 5, 3, 200, 192);
            tc.verifyFalse(contains([f.msg_tr f.msg_en], {'%s', 'NaN'}));
        end

        function testSpacerFillsTheGapOfTheInnerRings(tc, arch)
            P = plan(arch);
            for p = P.parts(~cellfun(@isempty, regexp({P.parts.id}, '^spacer_[a-z]+$')))
                shaft = extractAfter(p.id, 'spacer_');
                q = P.parts(strcmp({P.parts.id}, ['brg_' shaft '_qj']));
                tc.verifyEqual(p.qty, q.qty);
                tc.verifyEqual(of(p, 'bore'), q.bearing.d, 'AbsTol', 1e-9);
                tc.verifyEqual(of(p, 'W'), 11, 'AbsTol', 1e-9);
                for k = 1:p.qty
                    tc.verifyEqual(p.instances(k).t, q.instances(k).t + [0 0 q.bearing.B], 'AbsTol', 1e-9);
                    r = P.parts(startsWith({P.parts.id}, ['brg_' shaft '_roller']));
                    t = vertcat(r.instances);
                    t = vertcat(t.t);
                    tc.verifyTrue(any(vecnorm(t - p.instances(k).t - [0 0 11], 2, 2) < 1e-9), p.id);
                end
                on = P.layout.seats(strcmp({P.layout.seats.part}, p.id)).on;
                tc.verifyEqual(on, P.layout.seats(strcmp({P.layout.seats.part}, q.id)).on);
            end
        end

        function testSelectedBearingsOfUnlikeSize(tc)
            % a QJ smaller than its roller: one liner with two bores, one hole in the housing
            res = designCase('M1', 'search');                  % its propeller shaft is 75 mm thick
            sel = struct('position', 'prop_qj', 'designation', 'X', 'd', 75, 'D', 130, 'B', 25, 'catalog_ref', 'x');
            P = gbd.cad.partPlan(res, struct('bearings', sel));
            p = P.parts(strcmp({P.parts.id}, 'liner_prop_out'));
            tc.verifyEqual([of(p, 'seat_d_1'), of(p, 'seat_d_2'), of(p, 'D_out')], [132 140 150], 'AbsTol', 1e-9);
            tc.verifyEmpty(cadClashes(P));
            tc.verifyEqual(p.volume_mm3, counted(p), 'RelTol', 4e-3);
        end

        function testNamesInBothLanguages(tc, arch)
            P = plan(arch);
            for p = P.parts(ismember({P.parts.kind}, {'liner', 'spacer', 'retainer'}))
                tc.verifyNotEmpty(p.name_tr, p.id);
                tc.verifyNotEmpty(p.name_en, p.id);
                tc.verifyEqual(p.mass_model_kg, 0);
                m = gbd.cad.manufacturingType(p);
                tc.verifyTrue(any(strcmp(m.type, {'bar', 'forged'})), p.id);
                tc.verifyEqual(gbd.cad.partMaterial(p).grade, '4340');
            end
        end

        % ---- what keeps the liners along their axis
        function testALinerThatIsPushedStandsBetweenStepAndRing(tc, arch)
            P = plan(arch);
            houses = P.parts(strcmp({P.parts.kind}, 'housing'));
            for s = P.layout.liners
                tc.verifyEqual(isempty(s.hold), s.push_kN == 0, s.part);
                if isempty(s.hold)
                    tc.verifyEmpty(s.ring);
                    continue
                end
                h = s.hold;
                tc.verifyTrue(h.ok && isempty(h.weak), s.part);
                p = P.parts(strcmp({P.parts.id}, s.part));
                g = P.parts(strcmp({P.parts.id}, s.ring));
                on = P.layout.seats(strcmp({P.layout.seats.part}, s.part)).on;
                b = houses(strcmp({houses.id}, on));
                xy = p.instances(1).t(1:2);
                ends = p.instances(1).t(3) + [0, of(p, 'L')];
                % points in the frame of the plan, looked up in the part itself
                solid = @(q, r, z) mean(partHolds(q, ringOf(r, z) + [xy 0] - q.instances(1).t, 0));
                R = s.D_mm / 2;
                [open, shut] = deal(ends(1 + (h.side > 0)), ends(1 + (h.side < 0)));
                % the ring lies over the open end of the bore, screwed to the housing round it
                tc.verifyEqual(solid(g, R - 0.5, open + h.side * h.ring.t / 2), 1, s.part);
                X = ringOf(h.ring.D_o / 2 - 0.5, open - h.side * 0.5);
                for f = h.ring.flats.'                           % at a straight edge: along the edge
                    e = [cosd(f(1)); sind(f(1))];
                    X(:, 1:2) = X(:, 1:2) - max(X(:, 1:2) * e - (f(2) - 0.5), 0) * e.';
                end
                tc.verifyTrue(all(partHolds(b, X + [xy 0] - b.instances(1).t, 0)), s.part);
                % the bore of the housing goes on narrower behind the other end
                tc.verifyEqual(solid(b, h.step.D / 2 + 0.2, shut - h.side * h.step.t / 2), 1, s.part);
                tc.verifyEqual(solid(b, h.step.D / 2 - 0.2, shut - h.side * h.step.t / 2), 0, s.part);
                % without the ring the way of the liner to the outside is free
                for z = linspace(open, open + h.side * 60, 13)
                    tc.verifyEqual(solid(b, R - 0.05, z + h.side * 0.05), 0, s.part);
                end
                % its screws: metal of the housing round every insert and below it, a hole in the middle
                a = h.screw.angles;
                for d = [0, h.screw.d / 2 + 2]
                    X = arrayfun(@(a) ringOf(d, open - h.side * h.screw.insert / 2) + h.screw.D_bc / 2 * [cosd(a), sind(a), 0], a, ...
                        'UniformOutput', false);
                    tc.verifyEqual(mean(partHolds(b, vertcat(X{:}) + [xy 0] - b.instances(1).t, 0)), double(d > 0), s.part);
                end
                X = h.screw.D_bc / 2 * [cosd(a); sind(a); 0 * a].' + [xy, open - h.side * (h.screw.depth + 2)] - b.instances(1).t;
                tc.verifyTrue(all(partHolds(b, X, 0)), s.part);
                tc.verifyGreaterThanOrEqual(h.screw.depth, h.screw.L - h.ring.t, s.part);
                tc.verifyGreaterThanOrEqual(h.screw.L - h.ring.t, h.screw.insert, s.part);
            end
        end

        function testEveryRingTurnsClearOfTheShaft(tc, arch)
            P = plan(arch);
            for g = P.parts(strcmp({P.parts.kind}, 'retainer'))
                key = erase(g.id, 'retainer_');
                shaft = P.parts(ismember({P.parts.id}, {key, [key '_shaft']}));
                tc.assertNumElements(shaft, 1, g.id);
                r = of(g, 'bore') / 2 - 1;
                z = g.instances(1).t(3) + linspace(0, of(g, 'L'), 9).';
                for k = 1:numel(z)
                    X = ringOf(r, z(k)) + [g.instances(1).t(1:2) 0] - shaft.instances(1).t;
                    tc.verifyFalse(any(partHolds(shaft, X, 0)), g.id);
                end
                V = pi / 4 * (of(g, 'D_out')^2 - of(g, 'bore')^2 - of(g, 'n_screws') * of(g, 'd_hole')^2) * of(g, 'L');
                if any(startsWith({g.features.name}, 'Flat'))
                    tc.verifyLessThan(g.volume_mm3, V, g.id);
                    tc.verifyEqual(g.volume_mm3, counted(g), 'RelTol', 0.01, g.id);
                else
                    tc.verifyEqual(g.volume_mm3, V, 'RelTol', 1e-9, g.id);
                end
            end
        end

        function testTheLinersOfTheBenchmarkEnginesAreHeld(tc)
            % the T56 pushes the hardest, 70.7 kN: its ring needs screws beyond M12
            for id = cellstr(gbd.lib.engines('benchmark').id).'
                P = gbd.cad.partPlan(gbd.run(gbd.accept.inputsOf(id{1})));
                hold = P.layout.liners([P.layout.liners.push_kN] > 0);
                tc.assertNotEmpty(hold, id{1});
                for h = [hold.hold]
                    tc.verifyTrue(h.ok, [id{1} ': ' strjoin(h.weak, ', ')]);
                end
                tc.verifyFalse(any(ismember({P.findings.code}, {'liner_thrust', 'retainers_meet'})), id{1});
            end
        end

        function testTheHoldOfThePropellerShaftOfM0ByHand(tc)
            % the numbers of the design, the rest by hand: 32.8 kN on a QJ and a roller 100 x 180
            res = designCase('M0');
            P = plan('M0');
            s = P.layout.liners(strcmp({P.layout.liners.ring}, 'retainer_prop'));
            h = s.hold;
            q = P.parts(strcmp({P.parts.id}, 'brg_prop_qj')).bearing;
            [~, M] = gbd.arch.layout.propMoments(res.R.in);
            F = 1e3 * s.push_kN;
            tc.verifyEqual(h.P, F, 'RelTol', 1e-9);
            e = min(1e3 * M / F, (q.d + q.D) / 4);
            tc.verifyEqual(h.e, e, 'RelTol', 1e-9);
            % the step: contact, and the root of a strip of 1 mm width
            rim = q.D / 2 - 0.16 * (q.D - q.d) / 2;
            r = (rim + q.D / 2) / 2;
            p = F * peakOf(e / r) / (pi * (q.D^2 / 4 - rim^2));
            line = F * peakOf(e / r) / (pi * s.D_mm);
            sigma = sqrt((6 * line * (s.D_mm / 2 - r) / h.step.t^2)^2 + 3 * (line / h.step.t)^2);
            tc.verifyEqual([h.step.p, h.step.sigma], [p, sigma], 'RelTol', 1e-6);
            tc.verifyEqual(h.step.limit, 192 * 0.88, 'RelTol', 1e-9);
            tc.verifyTrue(max(p, sigma) <= h.step.limit);
            % the screws: the share of one, times the lever of the ring, times 1.5 for a broken neighbour
            [b, d] = deal(h.screw.D_bc / 2, h.screw.d);
            [o, rc] = deal(h.ring.D_o / 2, (q.D + s.D_mm) / 4);
            one = F / h.screw.n * peakOf(e / rc) * (1 + (b - rc) / (o - b)) * 1.5;
            tc.verifyEqual(h.screw.F, one, 'RelTol', 1e-6);
            tc.verifyLessThanOrEqual(h.screw.F, h.screw.F_max * (1 + 1e-9));
            tc.verifyGreaterThanOrEqual(2 * pi * b / h.screw.n, 4 * d - 1e-9);
            % the ring does not lift: the least preload of the bolt page is more than what the load takes off
            S = gbd.calc.bolt.spec();
            in = gbd.calc.defaults(S);
            [in.bolt_mode, in.thread, in.strength_class] = deal('axial', h.screw.thread, ['c' strrep(h.screw.class, '.', '_')]);
            in.FA_N = one;
            B = gbd.calc.bolt.compute(in);
            tc.verifyEqual({B.checks.id; B.checks.state}, {'bolt_load', 'separation'; 'pass', 'pass'});
            % its fatigue: rolled thread, 150/d + 45 MPa over 1.5
            As = B.rows(strcmp({B.rows.id}, 'As')).value;
            tc.verifyLessThanOrEqual(in.Phi * one / (2 * As), (150 / d + 45) / 1.5);
            % the thread in the hot casting: pi dm Fs L/3
            pitch = B.rows(strcmp({B.rows.id}, 'P')).value;
            tc.verifyEqual(h.screw.pull, pi * (d + 0.65 * pitch) * 0.6 * 310 * 0.88 * h.screw.insert / 3, 'RelTol', 1e-9);
            tc.verifyGreaterThanOrEqual(h.screw.pull, h.screw.pull_need);
            % the ring bends as a strip about the bolt circle
            t = h.ring.t;
            sigma = 6 * F * peakOf(e / rc) * 1.5 * (b - rc) / ((2 * pi * b - h.screw.n * of(P.parts(strcmp({P.parts.id}, ...
                'retainer_prop')), 'd_hole')) * t^2);
            tc.verifyEqual(h.ring.sigma, sigma, 'RelTol', 1e-6);
            tc.verifyLessThanOrEqual(sigma, h.ring.limit);
        end

        function testRingsOfCloseShaftsHaveStraightEdges(tc)
            % the two rings of M1: the metal between their liners is shared, the running clearance stays
            P = plan('M1');
            L = P.layout.liners(~cellfun(@isempty, {P.layout.liners.hold}));
            L = L(ismember({L.ring}, {'retainer_pinion', 'retainer_mid'}));
            tc.assertNumElements(L, 2);
            h = [L.hold];
            a = norm(h(1).xy - h(2).xy);
            g = (a - (L(1).D_mm + L(2).D_mm) / 2 - 2) / 2;
            tc.verifyGreaterThanOrEqual(g, 5);                   % as thick as the wall of the housing
            for k = 1:2
                [q, o] = deal(h(k), h(3 - k));
                f = q.ring.flats;
                tc.assertSize(f, [1 2]);
                to = o.xy - q.xy;
                tc.verifyEqual([cosd(f(1)), sind(f(1))], to / a, 'AbsTol', 1e-9);
                tc.verifyEqual(f(2), L(k).D_mm / 2 + g, 'AbsTol', 1e-9);
                % every screw keeps twice its diameter from the edge, on the places of an even circle
                [n, d, rb] = deal(q.screw.places, q.screw.d, q.screw.D_bc / 2);
                tc.verifyGreaterThan(n, q.screw.n);
                tc.verifyTrue(all(rb * cosd(q.screw.angles - f(1)) + 2 * d <= f(2) + 1e-9));
                step = diff(q.screw.angles) * n / 360;
                tc.verifyEqual(step, round(step), 'AbsTol', 1e-9);
                % by hand: the most loaded screw has half the angle of three spaces, one neighbour broken
                A = sort(mod(q.screw.angles - f(1), 360));
                gap = A(1) + 360 - A(end);                       % over the edge
                qj = P.parts(strcmp({P.parts.id}, ['brg_' erase(L(k).ring, 'retainer_') '_qj'])).bearing;
                tc.assertEqual(q.side, -1);                      % the ring lies on the four-point bearing
                rc = qj.D / 2 - 0.16 * (qj.D - qj.d) / 4;
                Q = q.P * peakOf(q.e / rc);
                tc.verifyEqual(q.screw.F, Q * (1 + (rb - rc) / (q.ring.D_o / 2 - rb)) * (gap + 720 / n) / 720, 'RelTol', 1e-6);
                tc.verifyLessThanOrEqual(q.screw.F, q.screw.F_max * (1 + 1e-9));
                % the ring along the edge, a beam between the two screws beside it
                [b, t] = deal(f(2) - q.ring.D_i / 2, q.ring.t);
                s = zeros(1, 2);
                for j = 1:2
                    al = (gap + (j - 1) * 360 / n) / 2 * pi / 180;
                    W = Q * al / pi;
                    M = W / 2 * (rb * sin(al) - rc * (1 - cos(al)) / al);
                    T = W / 2 * abs(rc * sin(al) / al - rb * cos(al));
                    s(j) = sqrt((6 * M / (b * t^2))^2 + 3 * (3 * T / (b * t^2) * (1 + 0.6 * t / b))^2);
                end
                tc.verifyGreaterThanOrEqual(q.ring.sigma, max(s(1), s(2) / 1.5) * (1 - 1e-9));
                tc.verifyLessThanOrEqual(q.ring.sigma, q.ring.limit);
                % the part itself: metal just inside the edge, none beyond it, the other ring clear of it
                p = P.parts(strcmp({P.parts.id}, L(k).ring));
                in = p.instances(1);
                X = [q.xy + (f(2) + [-0.3; 0.3]) * to / a, mean(q.ring.z) * [1; 1]] - in.t;
                tc.verifyEqual(partHolds(p, X * in.R, 0).', [true false]);
            end
            tc.verifyEqual(h(1).ring.flats(2) + h(2).ring.flats(2), a - 2, 'AbsTol', 1e-9);
        end

        function testTheThrustAheadGoesWhereTheHousingLoadsHaveIt(tc, arch)
            P = plan(arch);
            H = gbd.calc.housingfea.designHousing(designCase(arch), true);
            names = {'pinion', 'input'; 'mid', 'mid'; 'idler', 'idler_r'; 'prop', 'prop'};
            for s = P.layout.liners(~cellfun(@isempty, {P.layout.liners.hold}))
                shaft = char(extractBetween(s.part, 'liner_', '_'));
                q = H.seats(strcmp({H.seats.part}, names{strcmp(names(:, 1), shaft), 2}) & strcmp({H.seats.role}, 'qj'));
                tc.assertNotEmpty(q, s.part);
                outwards = sign(q(1).F(3)) == s.hold.side;
                tc.verifyEqual(strcmp(s.hold.main, 'ring'), outwards, s.part);
                tc.verifyLessThanOrEqual(abs(q(1).F(3)), s.hold.P * (1 + 1e-9), s.part);
            end
        end

        function testScrewsAndInsertsAreInThePartsList(tc, arch)
            P = plan(arch);
            H = P.layout.hardware;
            hold = [P.layout.liners.hold];
            n = 0;
            for h = hold
                n = n + h.screw.n;
                k = strcmp({H.thread}, h.screw.thread) & strcmp({H.class}, h.screw.class) & startsWith({H.id}, 'hold_screw');
                tc.verifyTrue(any(k));
            end
            for id = {'hold_screw', 'hold_insert'}
                tc.verifyEqual(sum([H(startsWith({H.id}, id{1})).qty, 0]), n, id{1});
            end
            codes = {P.findings.code};
            tc.verifyEqual(sum(strcmp(codes, 'liner_held')), numel(hold));
            tc.verifyFalse(any(strcmp(codes, 'retainers_meet')));
        end

        function testAWeakHoldIsSaid(tc)
            % a thrust that no ring round this liner can take
            b = struct('d', {50 50}, 'D', {90 90}, 'B', {20 20});
            h = gbd.cad.plan.linerHold(b, 100, 1, struct('P', 4e5, 'M', Inf, 'way', 1));
            tc.verifyFalse(h.ok);
            tc.verifyTrue(ismember('screws', h.weak));
            tc.verifyEmpty(gbd.cad.plan.linerHold(b, 100, 1, struct('P', 0, 'M', Inf, 'way', 1)));
            % more load never asks for less
            P = [2e3 5e3 1e4 2e4];
            A = zeros(1, 4);
            for k = 1:4
                h = gbd.cad.plan.linerHold(b, 100, -1, struct('P', P(k), 'M', Inf, 'way', 1));
                tc.verifyTrue(h.ok, sprintf('%g N', P(k)));
                tc.verifyEqual(h.main, 'step');
                A(k) = h.screw.n * h.screw.d^2;
            end
            tc.verifyTrue(issorted(A));
        end
    end
end

function [p, sigma] = cold(D, t, I)
% By hand: the pressure under a liner of the outside diameter D and the wall t, pressed with I [µm] at 20 °C
% into 5 mm of A357, and the equivalent stress at the bore, both at -40 °C [MPa].
I = I + 1e3 * D * (21.5e-6 - 11.9e-6) * 60;
[Qo, Qi] = deal((D / (D + 10))^2, ((D - 2 * t) / D)^2);
p = I / (1e3 * D * (((1 + Qo) / (1 - Qo) + 0.33) / 72000 + ((1 + Qi) / (1 - Qi) - 0.29) / 205000));
sigma = 2 * p / (1 - Qo);
end

function P = plan(arch)
persistent kept
if isempty(kept)
    kept = containers.Map();
end
if ~isKey(kept, arch)
    kept(arch) = gbd.cad.partPlan(designCase(arch));
end
P = kept(arch);
end

function t = leftBeside(P, b, i)
% What a gear beside the bearing b in its place i leaves between them for a liner [mm], Inf without one.
t = Inf;
c = gbd.cad.rule('running_clearance');
for g = P.parts(~cellfun(@isempty, {P.parts.gear}))
    if g.gear.internal
        continue
    end
    for j = g.instances
        z = g.surfaces(strcmp({g.surfaces.type}, 'gear_teeth'));
        z = j.t(3) + [z(1).z0, z(1).z1];
        d = norm(j.t(1:2) - i.t(1:2));
        if d > 1e-6 && z(1) - c < i.t(3) + b.bearing.B && z(2) + c > i.t(3)
            t = min(t, d - g.gear.da / 2 - c - b.bearing.D / 2);
        end
    end
end
end

function v = of(p, name)
v = p.params(strcmp({p.params.name}, name)).value;
end

function X = ringOf(r, z)
% Points round the axis on the radius r, at angles that no pattern of holes repeats.
a = (0:23).' * 137.508;
X = [r * cosd(a), r * sind(a), repmat(z, 24, 1)];
end

function V = counted(p)
% The volume of a part from points spread evenly over the cylinder round it. They follow a fixed rule:
% random points miss the volume of a thin liner by about 1 %, and other ones come on a worker.
n = 4e5;
u = mod(0.5 + (1:n).' .* 1.2207440846057596 .^ -(1:3), 1);
[R, L] = deal(of(p, 'D_out') / 2, of(p, 'L'));
r = R * sqrt(u(:, 1));
a = 2 * pi * u(:, 2);
in = partHolds(p, [r .* cos(a), r .* sin(a), L * u(:, 3)], 0);
V = pi * R^2 * L * mean(in);
end

function k = peakOf(c)
% The most loaded place of a circle against the mean, for a push that stands c radii off its
% centre: q = max(cos(phi) - s, 0), summed round the circle, s found by halving.
phi = 2 * pi * (0.5:1:20000)' / 20000;
[lo, hi] = deal(-1e3, 1 - 1e-6);
for k = 1:60
    s = (lo + hi) / 2;
    q = max(cos(phi) - s, 0);
    if sum(q .* cos(phi)) / sum(q) < c
        lo = s;
    else
        hi = s;
    end
end
k = max(q) / mean(q);
end
