classdef TorsionCalcTest < matlab.unittest.TestCase
    %TORSIONCALCTEST The torsional dynamics of a drive train (gbd.calc.torsion): the natural
    %   frequencies, speed ratios and sudden stop of the T700 example against a separate
    %   Python program, closed forms, a direct time
    %   integration of the torque step, planets as one rotor against separate ones, the drive
    %   train of a design of every architecture, missing propeller data, faults of the tables,
    %   advice that holds when it is followed, and the words of the tables on the page.

    methods (Test)

        function testBasics(tc)
            S = gbd.calc.torsion.spec();
            bad = struct('field', {'n1_rpm', 'T1_Nm', 'nhi_pct', 'blades', 'dip_mm', 'tstop_s', 'zeta', 'Kover', ...
                'rotors', 'links'}, 'value', {[], 0, 50, [], 130, 0, NaN, 0.5, [], []});
            verifyCalcBasics(tc, S, @gbd.calc.torsion.compute, bad);
            out = gbd.calc.torsion.compute(gbd.calc.defaults(S));
            tc.verifyEmpty(out.warnings);
            tc.verifyNumElements(out.figures, 4);
        end

        function testExampleModes(tc)
            % the reference, with four planets and with the planets as one rotor; and the defaults of
            % the page, which are this drive train to five digits
            f = [50.0018; 85.9642; 413.829; 839.118; 2730.02; 4083.77];
            for N = [4 1]
                [R, L] = earlierChain(N);
                M = gbd.calc.torsion.modes(gbd.calc.torsion.assemble(R, L));
                tc.verifyEqual(M.f(1:6), f, 'RelTol', 1e-5, sprintf('%d planet rotors', N));
                tc.verifyEqual(sum(M.share, 2), ones(numel(M.f), 1), 'AbsTol', 1e-12);
            end
            tc.verifyEqual(L.name(M.main(1:3)), {'prop_shaft'; 'quill_shaft'; 'floating_shaft'});
            out = gbd.calc.torsion.compute(gbd.calc.defaults(gbd.calc.torsion.spec()));
            tc.verifyEqual(arrayfun(@(k) rowValue(out, sprintf('mode%d', k)), (1:6)'), f, 'RelTol', 1e-4);
            % the closest mode of that project: the third above the turbine's 1x, by 11.7 %
            tc.verifyEqual(checkOf(out, 'resonance').value, 100 * (413.829 / (22000 / 60 * 1.01) - 1), 'AbsTol', 0.02);
        end

        function testSpeedRatios(tc)
            % the speed ratios, from the kinematics alone
            [R, L] = earlierChain(4);
            m = gbd.calc.torsion.assemble(R, L);
            tc.verifyEqual(m.motions, 1);
            r = @(name) m.ratio(find(strcmp(R.name, name), 1));
            tc.verifyEqual(r('gear'), 0.281818, 'RelTol', 1e-5);
            tc.verifyEqual(r('generator'), 0.54386, 'RelTol', 1e-5);
            tc.verifyEqual(r('carrier'), 0.0773282, 'RelTol', 1e-5);
            tc.verifyEqual(r('planets'), 0.171376, 'RelTol', 1e-5);
        end

        function testSuddenStop(tc)
            % the sudden stop: the turbine stops within 0.2 s; the peak from a Radau integration there
            for N = [4 1]
                [R, L] = earlierChain(N);
                m = gbd.calc.torsion.assemble(R, L);
                r = gbd.calc.torsion.stopResponse(m, 22000 * pi / 30, 0.2, 0.02);
                p = strcmp(L.name, 'prop_shaft');
                tc.verifyEqual(r.peak(p), 26130.3, 'RelTol', 1e-3);
                tc.verifyEqual(r.qs(p), 13361.3, 'RelTol', 1e-5);
                tc.verifyEqual(r.daf(p), r.peak(p) / r.qs(p), 'RelTol', 1e-12);
                [~, k] = max(abs(r.T(p, :)));
                tc.verifyLessThan(r.T(p, k), 0, 'the torque reverses');
            end
        end

        function testTwoRotorsClosedForm(tc)
            [J1, J2, k] = deal(0.5, 2, 1e5);
            [R, L] = twoRotors(J1, J2, k);
            M = gbd.calc.torsion.modes(gbd.calc.torsion.assemble(R, L));
            tc.verifyEqual(M.f, sqrt(k * (1 / J1 + 1 / J2)) / (2 * pi), 'RelTol', 1e-12);
            % a pair of gears: w² = k (r1²/J1 + r2²/J2), and the speed ratio r1/r2
            L.kind = {'external'};
            [L.k, L.rb_i_mm, L.rb_j_mm] = deal(1e9, 40, 100);
            m = gbd.calc.torsion.assemble(R, L);
            M = gbd.calc.torsion.modes(m);
            tc.verifyEqual(M.f, sqrt(1e9 * (0.04^2 / J1 + 0.1^2 / J2)) / (2 * pi), 'RelTol', 1e-12);
            tc.verifyEqual(m.ratio, [1; 0.4], 'RelTol', 1e-12);
            % a stop far longer than a period without damping: the static twist, doubled
            [R, L] = twoRotors(J1, J2, k);
            r = gbd.calc.torsion.stopResponse(gbd.calc.torsion.assemble(R, L), 100, 1, 0);
            tc.verifyEqual(r.qs, J2 * 100, 'RelTol', 1e-12);
            tc.verifyEqual(r.f1, sqrt(k / J2) / (2 * pi), 'RelTol', 1e-12);
            tc.verifyEqual(max(abs(r.T(r.t < 1))), 2 * J2 * 100, 'RelTol', 1e-3);
        end

        function testSteadyVibrationByHand(tc)
            % two rotors on a shaft without gears: the torque T on the second makes J1/(J1 + J2) T in the
            % shaft, times 1/|1 - q^2 + 2 i zeta q|. In resonance that is 1/(2 zeta)
            [J1, J2, zeta] = deal(0.5, 2, 0.02);
            f = 200;                                    % blade passing at 3,000 rpm with four blades
            [R, L] = twoRotors(J1, J2, (2 * pi * f)^2 / (1 / J1 + 1 / J2));
            m = gbd.calc.torsion.assemble(R, L);
            drive = struct('n1_rpm', 3000, 'T1_Nm', 1000, 'blades', 4, 'range', [1 1], 'prop', 0.075, 'gear', 0.01, 'zeta', zeta);
            r = gbd.calc.torsion.forcedResponse(m, L, drive);
            atRest = 0.075 * 1000 * J1 / (J1 + J2);
            tc.verifyEqual(r.steady, 1000, 'RelTol', 1e-9);
            tc.verifyEqual(r.T, atRest * (1 / (2 * zeta) + 1 / abs(1 - 2^2 + 2i * zeta * 2)), 'RelTol', 1e-9);
            tc.verifyEqual(r.x.name{r.which}, 'blades');
            % half the ripple is half the torque; far from resonance the damping does not count
            drive.prop = drive.prop / 2;
            tc.verifyEqual(gbd.calc.torsion.forcedResponse(m, L, drive).T, r.T / 2, 'RelTol', 1e-9);
            drive.range = [0.5 0.5];
            far = gbd.calc.torsion.forcedResponse(m, L, drive);
            tc.verifyEqual(far.T, atRest / 2 * (1 / abs(1 - 0.5^2 + 1i * zeta) + 1 / (2 * zeta)), 'RelTol', 1e-9, ...
                'at half the speed twice the blade passing is in resonance');
        end

        function testTheExcitationsHaveOneOrder(tc)
            % the page names an excitation of the vibration by its place in the list of the distances
            in = gbd.calc.defaults(gbd.calc.torsion.spec());
            c = gbd.calc.torsion.readChain(in.rotors, in.links);
            x = gbd.calc.torsion.resonance(c.model, in).x;
            V = gbd.calc.torsion.vibration(c.model, c.links, in, 1);
            tc.verifyEqual(V.r.x.f', [x.f], 'RelTol', 1e-9);
        end

        function testWhatAShaftStandsByHand(tc)
            % a bore-less propeller shaft of 60 mm without bending: W = pi/16 60^3 = 42,412 mm^3. With
            % S_e = 300, S_ut = 1000, sigma_m = 200 MPa, n_f = 1.5 and K_fs = 1.5 the amplitude is
            % 300 (1/1.5 - 0.2) = 140 MPa = sqrt(3) 1.5 T/W, so T = 2,285 N m
            s = struct('key', 'prop', 'd_o', 60, 'd_i', 0, 'T', 5000, ...
                'ref', struct('sh', struct('sigma_a', 0, 'sigma_m', 200, 'S_e', 300)));
            in = struct('nf_min', 1.5, 'shaft_su', 1000, 'Kfs', 1.5);
            T = 140 * pi / 16 * 60^3 / (sqrt(3) * 1.5) / 1000;
            tc.verifyEqual(T, 2285, 'AbsTol', 1);
            tc.verifyEqual(gbd.calc.torsion.shaftAmplitude(s, in), T, 'RelTol', 1e-12);
            % the bending takes its part: sqrt(140^2 - 84^2) = 112 MPa
            s.ref.sh.sigma_a = 84;
            tc.verifyEqual(gbd.calc.torsion.shaftAmplitude(s, in), T * 112 / 140, 'RelTol', 1e-12);
            s.ref.sh.sigma_a = 150;                     % nothing is left
            tc.verifyEqual(gbd.calc.torsion.shaftAmplitude(s, in), 5);
        end

        function testTheVibrationIsJudgedByWhatItDoes(tc)
            % a design in resonance is no fault by itself: what counts is the share of the strength.
            % The worst case only: a finding that the audit shows as not certain
            in = gbd.calc.defaults(gbd.calc.torsion.spec());
            out = gbd.calc.torsion.compute(in);
            tc.verifyEqual(out.checks(1).id, 'resonance', 'no strength is known in the example');
            c = gbd.calc.torsion.readChain(in.rotors, in.links);
            V = gbd.calc.torsion.vibration(c.model, c.links, in);
            q = find(strcmp(c.links.kind, 'shaft'), 1, 'last');
            [mid, most] = deal(V(1).r.T(q), V(2).r.T(q));
            tc.assertGreaterThan(most, 1.05 * mid);
            for k = {1.1 * most, 'pass', {}; (mid + most) / 2, 'finding', {'vibration'}; 0.9 * mid, 'finding', {}}'
                in.links.Ta_Nm = NaN(height(in.links), 1);
                in.links.Ta_Nm(q) = k{1};
                out = gbd.calc.torsion.compute(in);
                tc.verifyEqual({out.checks(1).id, out.checks(1).state}, {'vibration', k{2}});
                tc.verifyEqual(out.unsure, k{3});
                tc.verifyEqual(out.rows(strcmp({out.rows.id}, 'share')).value, 100 * mid / k{1}, 'RelTol', 1e-9);
                tc.verifyEqual(any(strcmp({out.warnings.code}, 'torsion_resonance')), strcmp(k{2}, 'finding'));
                tc.verifyTrue(contains(jsonencode(gbd.calc.torsion.story(in, out)), 'yorulma'));
            end
            % the ripple of the torque counts only where a strength is known
            in.prop_pct = NaN;
            out = gbd.calc.torsion.compute(in);
            tc.verifyEqual({out.checks(1).state, out.headline.state}, {'not_evaluated', 'not_evaluated'});
            in.links.Ta_Nm(q) = NaN;
            tc.verifyEqual(gbd.calc.torsion.compute(in).checks(1).id, 'resonance');
            tc.verifyFalse(any(strcmp({gbd.calc.torsion.compute(in).warnings.field}, 'prop_pct')));
            in.links.Ta_Nm(q) = -1;
            tc.verifyTrue(any(strcmp({gbd.calc.torsion.compute(in).warnings.code}, 'torsion_fault_strength')));
        end

        function testStepOnARigidChainDoublesTheIncrement(tc)
            % two rotors, no damping, torque at once: the shaft takes J2/(J1 + J2) of the
            % added torque and overshoots to twice that
            [R, L] = twoRotors(0.5, 2, 1e5);
            m = gbd.calc.torsion.assemble(R, L);
            r = gbd.calc.torsion.stepResponse(m, 300, 1.5, 0, 0);
            tc.verifyEqual(r.start, 300, 'RelTol', 1e-12);
            tc.verifyEqual(r.final, 300 + 150 * 2 / 2.5, 'RelTol', 1e-12);
            tc.verifyEqual(r.peak, 300 + 2 * 150 * 2 / 2.5, 'RelTol', 1e-6);
            tc.verifyEqual(r.daf, 2, 'RelTol', 1e-6);
            % a slow rise does not overshoot
            r = gbd.calc.torsion.stepResponse(m, 300, 1.5, 5, 0.02);
            tc.verifyEqual(r.daf, 1, 'AbsTol', 0.01);
        end

        function testStepAgainstTimeIntegration(tc)
            % the earlier drive train, its torque up by half within 0.03 s: the closed modal
            % response against ode45 on M q'' + C q' + K q = f with the modal damping matrix
            [R, L] = earlierChain(1);
            m = gbd.calc.torsion.assemble(R, L);
            [T0, ramp, zeta] = deal(400, 0.03, 0.02);
            r = gbd.calc.torsion.stepResponse(m, T0, 1.5, ramp, zeta);
            n = height(R);
            M = gbd.calc.torsion.modes(m);
            C = m.M * M.Phi * diag(2 * zeta * 2 * pi * M.f) * M.Phi' * m.M;
            rise = zeros(n, 1);
            rise(1) = 0.5 * T0;
            f = @(t, y) [y(n + 1:end); m.M \ (rise * min(t / ramp, 1) - C * y(n + 1:end) - m.K * y(1:n))];
            t = linspace(0, 0.08, 161);
            [~, y] = ode45(f, t, zeros(2 * n, 1), odeset('RelTol', 1e-8, 'AbsTol', 1e-11));
            T = r.start + m.arm .* m.k .* (m.A * y(:, 1:n)');
            p = find(strcmp(L.name, 'prop_shaft'));
            tc.verifyEqual(interp1(r.t, r.T(p, :), t), T(p, :), 'AbsTol', 1e-3 * r.peak(p));
            tc.verifyEqual(r.start(p), T0 * 12.9318996416, 'RelTol', 1e-6);
        end

        function testPartsThatMoveAlikeAreOneRotor(tc)
            % the lumped rotor (summed inertia, summed stiffness) has the in-phase
            % frequencies of the train with separate parts; the others come N - 1 times each
            % and do not twist the propeller shaft
            cases = {'M1', {'planets'}, []; 'M2', {'planets1'}, []; 'M3', {'idler_gears', 'idler_pinions'}, 2; ...
                'M4', {'planets'}, []};
            for k = 1:size(cases, 1)
                [arch, names, N] = cases{k, :};
                res = designCase(arch);
                P = gbd.arch.parts(res);
                if isempty(N)
                    N = P.planetary(1).N;
                end
                c = gbd.calc.torsion.designChain(res);
                one = gbd.calc.torsion.modes(gbd.calc.torsion.assemble(c.rotors, c.links));
                [R, L] = separated(c, names, N);
                m = gbd.calc.torsion.assemble(R, L);
                tc.verifyEqual(m.motions, 1, arch);
                all = gbd.calc.torsion.modes(m);
                tc.verifyNumElements(all.f, numel(one.f) + (N - 1) * numel(names), arch);
                spread = zeros(1, numel(all.f));
                for name = names
                    phi = all.Phi(strcmp(R.name, name{1}), :);
                    spread = max(spread, max(abs(phi - mean(phi, 1)), [], 1) ./ max(abs(all.Phi), [], 1));
                end
                inPhase = spread < 1e-6;
                tc.verifyEqual(all.f(inPhase), one.f, 'RelTol', 1e-7, arch);
                rest = reshape(all.f(~inPhase), N - 1, []);
                tc.verifyEqual(rest, repmat(rest(1, :), N - 1, 1), 'RelTol', 1e-7, arch);
                share = all.share(~inPhase, end);       % of the propeller shaft
                tc.verifyLessThan(share, 1e-12, arch);
            end
        end

        function testChainOfEveryArchitecture(tc)
            % the drive train turns at the design's ratio and carries its torques; the page
            % takes it and evaluates every check
            S = gbd.calc.torsion.spec();
            C = gbd.arch.catalog();
            for arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
                res = designCase(arch{1});
                c = gbd.calc.torsion.designChain(res);
                m = gbd.calc.torsion.assemble(c.rotors, c.links);
                tc.verifyEqual(m.motions, 1, arch{1});
                F = gbd.calc.torsion.simscapeForms(c.links);        % its Simscape model
                tc.verifyEqual({F.name}, {['torsion_' arch{1}]});
                i = C(strcmp({C.code}, arch{1})).describe(res.R.best, 'en').ratio;
                tc.verifyEqual(1 / m.ratio(end), i, 'RelTol', 1e-9, arch{1});
                tc.verifyTrue(all(c.rotors.J_kgm2 > 0) && all(c.links.k > 0), arch{1});
                % the steady torques of the links are those the design was sized at
                in = res.R.in;
                T = gbd.calc.torsion.stepResponse(m, in.T_PT, 1, 0, 0).start;
                tc.verifyGreaterThan(T, 0, [arch{1} ': a turbine that drives loads every link in the same sense']);
                at = @(name) T(strcmp(c.links.name, name));
                tc.verifyEqual(at('input_line'), in.T_PT, 'RelTol', 1e-9, arch{1});
                tc.verifyEqual(at('prop_shaft'), in.T_PT * i, 'RelTol', 1e-9, arch{1});
                P = gbd.arch.parts(res);
                for s = 1:numel(P.planetary)
                    name = 'sun_mesh';
                    if numel(P.planetary) > 1
                        name = sprintf('sun_mesh%d', s);
                    end
                    if ~(strcmp(arch{1}, 'M2') && s == 2)   % sized at the largest torque of its pairs
                        tc.verifyEqual(at(name), P.planetary(s).Ts, 'RelTol', 1e-9, arch{1});
                    end
                end
                sets = gbd.calc.torsion.designSets(res);
                tc.verifyNumElements(sets, 1, arch{1});
                out = gbd.calc.torsion.compute(withSet(S, sets));
                gbd.calc.validateOut(out, S);
                if abs(in.n_PT / 22000 - 1) > 0.05          % no longer the T700's turbine: asked for
                    tc.verifyEqual(sets.values.torsion_engine, 'own', arch{1});
                    tc.verifyTrue(all(strcmp({out.checks.state}, 'not_evaluated')), arch{1});
                    own = withSet(S, sets);
                    p = gbd.calc.torsion.inputLine();
                    own.rotors.J_kgm2(1:2) = [p.J_PT_kgm2; p.J_hub_kgm2];
                    own.links.k(1) = p.k_input_Nmrad;
                    [own.nlo_pct, own.nhi_pct, own.tstop_s] = deal(90, 101, 0.22);
                    out = gbd.calc.torsion.compute(own);
                end
                tc.verifyFalse(any(strcmp({out.checks.state}, 'not_evaluated')), arch{1});
                tc.verifyEqual(rowValue(out, 'ratio'), i, 'RelTol', 1e-9, arch{1});
            end
            tc.verifyEmpty(gbd.calc.torsion.designChain([]).rotors);
        end

        function testAnotherEngineHasNoBorrowedTurbine(tc)
            % the design of another engine: the turbine, its coupling and the line to the
            % gearbox are blank, and so is the time of a sudden stop; the page names the
            % cells. What is published of the engine, its speed range, comes with it
            res = designCase('M1');
            res.params.engine_id = 'ct7_9';
            res.params.n_cont_pct = 100.91;
            s = gbd.calc.torsion.designSets(res);
            tc.verifyTrue(all(isnan(s.values.rotors.J_kgm2(1:2))));
            tc.verifyTrue(isnan(s.values.links.k(1)));
            tc.verifyEqual({s.values.nlo_pct, s.values.nhi_pct, s.values.tstop_s}, {90.25, 100.91, []});
            t700 = gbd.calc.torsion.designSets(designCase('M1')).values;     % its own rows as well
            tc.verifyEqual([t700.nlo_pct, t700.nhi_pct, t700.tstop_s], [90 101 0.22]);
            S = gbd.calc.torsion.spec();
            out = gbd.calc.torsion.compute(withSet(S, s));
            gbd.calc.validateOut(out, S);
            tc.verifyTrue(all(strcmp({out.checks.state}, 'not_evaluated')));
            tc.verifyEqual(nnz(strcmp({out.warnings.code}, 'torsion_rotor_inertia')), 2);
            tc.verifyTrue(any(strcmp({out.warnings.code}, 'torsion_fault_stiffness')));
            tc.verifyFalse(any(strcmp({S.inputs(strcmp({S.inputs.id}, 'torsion_engine')).choices}, 'borrowed')));
        end

        function testInertiasFromTheMassModel(tc)
            % a ring with the mass and the outer diameter of the mass model: ρ π b
            % (d⁴ - d_i⁴)/32 with d_i² = (1 - φ) d², φ 0.75 for the pinion and 0.45 for the
            % gear; the planets' mass at their centres belongs to the carrier
            res = designCase('M1');
            J = gbd.calc.torsion.partInertias(res);
            [L, in] = deal(res.R.best, res.R.in);
            ring = @(d, b, fill) in.rho_steel * pi * b * d^4 * (1 - (1 - fill)^2) / 32 * 1e-6;
            tc.verifyEqual(J.pinion, ring(L.s1.g.d1, L.s1.b, 0.75), 'RelTol', 1e-12);
            tc.verifyEqual(J.gear, ring(L.s1.g.d2, L.s1.b, 0.45), 'RelTol', 1e-12);
            tc.verifyEqual(J.sun, ring(L.s2.ds, L.s2.b, 0.7), 'RelTol', 1e-12);
            r = (L.s2.ds + L.s2.dp) / 2000;
            plates = ring(L.s2.ds + 2 * L.s2.dp, 0.5 * L.s2.b, 0.55);
            pins = L.t.N * rgb_mass('shaft', in, L.s2.brg.d_pin, L.s2.brg.d_pin / 2, 1.5 * L.s2.b);
            tc.verifyEqual(J.carrier, plates + (pins + L.t.N * L.s2.m_planet) * r^2, 'RelTol', 1e-12);
            % the line of the T700, in series
            p = gbd.calc.torsion.inputLine();
            tc.verifyEqual(p.k_input_Nmrad, 38599, 'RelTol', 1e-5);
            tc.verifyEqual(p.J_PT_kgm2, 0.062 * 1.3558179, 'RelTol', 2e-3);
            % values given instead of the T700's, and a softer gear blank
            c = gbd.calc.torsion.designChain(res);
            d = gbd.calc.torsion.designChain(res, struct('J_PT_kgm2', 0.2, 'k_input_Nmrad', 1e5, 'C_R', 0.8));
            tc.verifyEqual([d.rotors.J_kgm2(1), d.links.k(1)], [0.2, 1e5]);
            mesh = ~strcmp(c.links.kind, 'shaft');
            tc.verifyEqual(d.links.k(mesh), 0.8 * c.links.k(mesh), 'RelTol', 1e-12);
        end

        function testMissingPropellerData(tc)
            % a project without the propeller's inertia and blades: both asked for on their
            % fields, nothing passes, no inertia taken as zero
            S = gbd.calc.torsion.spec();
            res = designCase('M1');
            res.R.in.Ip_prop = NaN;
            res.params.prop_Ip_kgm2 = NaN;
            res.params.prop_blades = NaN;
            in = withSet(S, gbd.calc.torsion.designSets(res));
            tc.verifyEmpty(in.blades);
            out = gbd.calc.torsion.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual({warningsOn(out, 'rotors').code}, {'torsion_propeller_inertia'});
            tc.verifyEqual({warningsOn(out, 'blades').code}, {'calc_input_missing'});
            tc.verifyTrue(all(strcmp({out.checks.state}, 'not_evaluated')));
            tc.verifyEmpty(out.figures);
            last = find(strcmp(in.rotors.name, 'propeller'));
            in.rotors.J_kgm2(last) = 0;
            out = gbd.calc.torsion.compute(in);
            tc.verifyEqual({warningsOn(out, 'rotors').code}, {'torsion_propeller_inertia'});
            % the inertia alone: the modes are there, the vibration still waits for the blades
            in.rotors.J_kgm2(last) = 15;
            out = gbd.calc.torsion.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(checkOf(out, 'vibration').state, 'not_evaluated');
            tc.verifyEqual(checkOf(out, 'stop_torque').state, 'pass');
            tc.verifyGreaterThan(rowValue(out, 'mode1'), 0);
        end

        function testFaultsOfTheTables(tc)
            % each fault is said on its table with what to do; nothing is evaluated
            S = gbd.calc.torsion.spec();
            base = gbd.calc.defaults(S);
            cases = {
                'rotors', @(t) setCell(t, 'J_kgm2', 4, -1), 'torsion_rotor_inertia'
                'rotors', @(t) setCell(t, 'name', 1, 'gear'), 'torsion_order'
                'rotors', @(t) t([], :), 'torsion_rotors_empty'
                'links', @(t) t([], :), 'torsion_links_empty'
                'links', @(t) setCell(t, 'kind', 2, ''), 'torsion_fault_kind'
                'links', @(t) setCell(t, 'j', 1, 14), 'torsion_fault_rotor'
                'links', @(t) setCell(t, 'j', 1, 1), 'torsion_fault_rotor'
                'links', @(t) setCell(t, 'carrier', 8, 0), 'torsion_fault_rotor'
                'links', @(t) setCell(t, 'carrier', 1, 5), 'torsion_fault_extra'
                'links', @(t) setCell(t, 'k', 1, 0), 'torsion_fault_stiffness'
                'links', @(t) setCell(t, 'rb_j_mm', 4, NaN), 'torsion_fault_radius'
                'links', @(t) setCell(t, 'rb_j_mm', 9, 20), 'torsion_fault_ring'
                'links', @(t) t([1:6, 8:end], :), 'torsion_open'
                'links', @(t) setRow(t, 11, {'other', 'shaft', 4, 5, 0, 1e5, 0, 0, 0, NaN}), 'torsion_locked'
                'links', @(t) setRow(t, 11, {'other', 'shaft', 10, 11, 0, 1e5, 0, 0, 0, NaN}), 'torsion_prop_shaft'
                'links', @(t) setCell(t, 'kind', 10, 'external'), 'torsion_fault_radius'};
            for k = 1:size(cases, 1)
                [field, change, code] = cases{k, :};
                in = base;
                in.(field) = change(in.(field));
                out = gbd.calc.torsion.compute(in);
                gbd.calc.validateOut(out, S);
                what = sprintf('case %d, %s', k, code);
                tc.verifyTrue(any(strcmp({warningsOn(out, field).code}, code)), what);
                tc.verifyTrue(all(strcmp({out.checks.state}, 'not_evaluated')), what);
            end
            % a blank row in between is not used, and the row numbers stay those of the page
            in = base;
            in.rotors = in.rotors([1:4, 12, 5:11], :);
            shift = @(x) x + (x > 4);
            for f = {'i', 'j', 'carrier'}
                in.links.(f{1}) = shift(in.links.(f{1}));
            end
            a = gbd.calc.torsion.compute(base);
            b = gbd.calc.torsion.compute(in);
            tc.verifyEqual([b.rows.value], [a.rows.value], 'RelTol', 1e-12);
        end

        function testAdviceHoldsWhenFollowed(tc)
            % the value a warning gives, entered as it is shown, lets the check pass
            S = gbd.calc.torsion.spec();
            base = gbd.calc.defaults(S);
            for blades = [3 6]
                in = base;
                in.blades = blades;
                out = gbd.calc.torsion.compute(in);
                if strcmp(checkOf(out, 'resonance').state, 'pass')
                    continue
                end
                w = warningsOn(out, 'links');
                tc.verifyEqual({w.code}, {'torsion_resonance'});
                t = regexp(w.action_en, 'in row (\d+) .*at (?:least|most) ([\d.,]+) N·m/rad', 'tokens', 'once');
                tc.assertNotEmpty(t, w.action_en);
                in.links.k(str2double(t{1})) = gbd.ui.parseNum(t{2}, 'en');
                again = gbd.calc.torsion.compute(in);
                tc.verifyEqual(checkOf(again, 'resonance').state, 'pass', w.action_en);
            end
            in = base;
            in.tstop_s = 0.02;
            w = warningsOn(gbd.calc.torsion.compute(in), 'tstop_s');
            in.tstop_s = shownNumber(tc, w.action_en);
            tc.verifyEqual(checkOf(gbd.calc.torsion.compute(in), 'stop_torque').state, 'pass', w.action_en);
            in = base;
            in.kstep = 3;
            w = warningsOn(gbd.calc.torsion.compute(in), 'kstep');
            in.kstep = shownNumber(tc, w.action_en);
            tc.verifyEqual(checkOf(gbd.calc.torsion.compute(in), 'step_factor').state, 'pass', w.action_en);
            in = base;
            [in.tramp_s, in.kstep] = deal(0, 1.7);
            out = gbd.calc.torsion.compute(in);
            tc.verifyEqual(checkOf(out, 'step_factor').state, 'finding');
            w = out.warnings(strcmp({out.warnings.code}, 'torsion_step'));
            in.(w.field) = shownNumber(tc, w.action_en);
            tc.verifyEqual(checkOf(gbd.calc.torsion.compute(in), 'step_factor').state, 'pass', w.action_en);
        end

        function testWordsOfTheTables(tc)
            % the tables show words, never the short names they keep; a word chosen in the
            % list of a cell is kept as its short name; the exports show the words
            T = gbd.tools.catalog();
            entry = T(strcmp({T.id}, 'advanced.torsion'));
            ctx = StubContext();
            fig = uifigure('Visible', 'off', 'Position', [60 60 1280 860]);
            tc.addTeardown(@() delete(fig));
            P = gbd.tools.CalcPage(uipanel(uigridlayout(fig, [1 1]), 'BorderType', 'none'), ctx, entry);
            for lang = {'tr', 'en'}
                ctx.Lang = lang{1};
                relabel(P);
                h = P.Fields.rotors;
                tc.verifyEqual(h.Data{1, 1}, gbd.ui.str('torsion_part_turbine', lang{1}));
                tc.verifyEqual(h.Data{12, 1}, '');
                tc.verifyEqual(h.ColumnFormat{2}, 'char');
                tc.verifyEqual(char(h.RowName), 'numbered');    % links refers to these numbers
                tc.verifyTrue(ismember(gbd.ui.str('torsion_part_sun', lang{1}), h.ColumnFormat{1}));
                tc.verifyEqual(P.Fields.links.Data{4, 2}, gbd.ui.str('torsion_kind_external', lang{1}));
            end
            choose = @(r, text) P.Fields.rotors.CellEditCallback(P.Fields.rotors, ...
                struct('Indices', [r 1], 'PreviousData', '', 'NewData', text, 'EditData', text));
            choose(12, gbd.ui.str('torsion_part_other', 'en'));
            tc.verifyEqual(P.In.rotors.name{12}, 'other');
            tc.verifyEqual(P.Fields.rotors.Data{12, 1}, gbd.ui.str('torsion_part_other', 'en'));
            choose(12, '—');
            tc.verifyEqual(P.In.rotors.name{12}, '');
            P.Fields.rotors.CellEditCallback(P.Fields.rotors, ...
                struct('Indices', [11 2], 'PreviousData', '15', 'NewData', '12.5', 'EditData', '12.5'));
            tc.verifyEqual(P.In.rotors.J_kgm2(11), 12.5);
            compute(P);
            tc.verifyEqual(P.Out.headline.state, 'pass');
            cells = gbd.report.calcSheet(entry, P.Spec, P.In, P.Out, 'tr');
            words = cells(cellfun(@ischar, cells));
            tc.verifyTrue(any(strcmp(words, 'Güç türbini')) && ~any(strcmp(words, 'turbine')));
            tc.verifyTrue(any(cellfun(@(x) isequal(x, 12.5), cells(:))));
            html = gbd.report.calcHtml(entry, P.Spec, P.In, P.Out, 'en');
            tc.verifyFalse(contains(html, 'class="error"'), 'every drawing and formula drawn');
            html = textOf(html);
            tc.verifySubstring(html, 'Power turbine');
            tc.verifyFalse(contains(html, 'prop_shaft'));
        end
    end
end

function [R, L] = earlierChain(N)
% The drive train of that program (its gear data and its
% inputs) with N rotors for its four planets.
G = 79.5e9;
kt = @(d_o, d_i, L) G * pi / 32 * (d_o^4 - d_i^4) / L;
series = @(k) 1 / sum(1 ./ k);
pack = 9.3e5;
c1 = 1000 * cos(0.360356324017);
c2 = 1000 * cos(0.349065850399);
[r1, r2, rag] = deal(0.0320935615927 * c1, 0.113880379845 * c1, 0.0590107422834 * c1);
[rs, rp, rr] = deal(0.045 * c2, 0.037 * c2, 0.119 * c2);
rotors = [{
    'turbine',        0.084
    'coupling_front', 0.0006
    'coupling',       0.0006
    'pinion',         0.00070831266325
    'gear',           0.0504233489061
    'accessory_gear', 0.000691377667033
    'generator',      0.012
    'sun',            0.00265459879111
    'carrier',        0.061 + 4 * 1.1167911897 * 0.082^2}
    repmat({'planets', 4 / N * 0.00121800039126}, N, 1)
    {'propeller',     15}];
links = {
    'turbine_stub',   'shaft',    1, 2, 0, series([kt(0.050, 0.030, 0.08), pack]), 0, 0
    'floating_shaft', 'shaft',    2, 3, 0, kt(0.066, 0.063, 0.55), 0, 0
    'coupling_shaft', 'shaft',    3, 4, 0, series([pack, kt(0.040, 0.024, 0.10)]), 0, 0
    'mesh1',          'external', 4, 5, 0, 20e9 * 0.052, r1, r2
    'mesh_accessory', 'external', 5, 6, 0, 20e9 * 0.010, r2, rag
    'quill_shaft',    'shaft',    6, 7, 0, series([kt(0.01048, 0, 0.015), kt(0.016, 0, 0.065)]), 0, 0
    'mid_shaft',      'shaft',    5, 8, 0, kt(0.045, 0.027, 0.15), 0, 0};
k = 4 / N * 20e9 * 0.06;
for p = 1:N
    links = [links; {
        'sun_mesh',  'sun',  8,     9 + p, 9, k, rs, rp
        'ring_mesh', 'ring', 9 + p, 0,     9, k, rp, rr}]; %#ok<AGROW>
end
links(end + 1, :) = {'prop_shaft', 'shaft', 9, 10 + N, 0, kt(0.120, 0.100, 0.61), 0, 0};
R = cell2table(rotors, 'VariableNames', {'name', 'J_kgm2'});
L = cell2table(links, 'VariableNames', {'name', 'kind', 'i', 'j', 'carrier', 'k', 'rb_i_mm', 'rb_j_mm'});
end

function [R, L] = twoRotors(J1, J2, k)
% Two rotors on one shaft.
R = table({'turbine'; 'propeller'}, [J1; J2], 'VariableNames', {'name', 'J_kgm2'});
L = table({'prop_shaft'}, {'shaft'}, 1, 2, 0, k, 0, 0, 'VariableNames', ...
    {'name', 'kind', 'i', 'j', 'carrier', 'k', 'rb_i_mm', 'rb_j_mm'});
end

function [R, L] = separated(c, names, N)
% The drive train c with each rotor of names as N rotors, every link to them as N links.
split = ismember(c.rotors.name, names);
count = 1 + (N - 1) * split;
first = cumsum([1; count(1:end - 1)]);
R = c.rotors(repelem((1:height(c.rotors))', count), :);
R.J_kgm2 = R.J_kgm2 ./ repelem(count, count);
L = c.links([], :);
for q = 1:height(c.links)
    ends = [c.links.i(q), c.links.j(q), c.links.carrier(q)];
    used = ends > 0;
    many = false(1, 3);
    many(used) = split(ends(used));
    n = 1 + (N - 1) * any(many);
    for p = 1:n
        row = c.links(q, :);
        row.k = row.k / n;
        new = ends;
        new(used) = first(ends(used));
        new(many) = new(many) + p - 1;
        [row.i, row.j, row.carrier] = deal(new(1), new(2), new(3));
        L = [L; row]; %#ok<AGROW>
    end
end
end

function t = setCell(t, name, row, value)
% The table with one cell changed.
if iscell(t.(name))
    t.(name){row} = value;
else
    t.(name)(row) = value;
end
end

function t = setRow(t, row, values)
% The table with one row changed.
t(row, :) = values;
end

function x = shownNumber(tc, text)
% The number after 'at least' or 'at most' in an English action.
t = regexp(text, 'at (?:least|most) ([\d.,]*\d)', 'tokens', 'once');
tc.assertNotEmpty(t, text);
x = gbd.ui.parseNum(t{1}, 'en');
end
