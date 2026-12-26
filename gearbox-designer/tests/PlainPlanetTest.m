classdef PlainPlanetTest < matlab.unittest.TestCase
    %PLAINPLANETTEST The plain journal bearing of a planet: the film table against the
    %   solver, the bearing against the plain bearing calculator, and the sizing of a
    %   planetary stage with it (gbd.arch.stage.filmTable, plainPlanet, plainPlanetarySize).

    methods (Test)

        function testFilmTableEqualsTheSolver(tc)
            K = gbd.arch.stage.filmTable();
            tc.verifyEqual(K.BD', 0.25:0.125:1.5);
            tc.verifySize(K.logSo, [11 22]);
            for BD = [0.25 0.75 1.5]
                S = gbd.calc.plainbearing.characteristics(BD);
                j = K.BD == BD;
                tc.verifyEqual(K.eps, S.eps, 'RelTol', 1e-9);
                tc.verifyEqual(exp(K.logSo(j, :)), S.So, 'RelTol', 1e-9);
                tc.verifyEqual(K.beta_deg(j, :), S.beta_deg, 'RelTol', 1e-9);
                tc.verifyEqual(K.fpsi(j, :), S.fpsi, 'RelTol', 1e-9);
                tc.verifyEqual(K.Q3(j, :), S.Q3, 'RelTol', 1e-9);
            end
        end

        function testBetweenTheWidthsOfTheTable(tc)
            % the eccentricity at the So the solver gives between the widths of the table:
            % the So of that eccentricity is within 2 % of it
            for BD = [0.43 0.81 0.27 1.45]
                S = gbd.calc.plainbearing.characteristics(BD);
                for e = 0.2:0.1:0.9
                    So = interp1(S.eps, S.So, e, 'pchip');
                    p = isothermal(60, 60 * BD, So);
                    back = interp1(S.eps, S.So, p.eps, 'pchip');
                    tc.verifyEqual(back, So, 'RelTol', 0.02, sprintf('B/D %g, eps %g', BD, e));
                end
            end
        end

        function testPlainPlanetEqualsTheCalculator(tc)
            % the same bearing by the calculator's heat balance, which solves its own film
            for c = [60 35 8000 6000; 45 40 3000 16000; 73 35 9000 16000; 50 30 500 12000]'
                [D, B, F, n] = deal(c(1), c(2), c(3), c(4));
                p = gbd.arch.stage.plainPlanet(D, B, F, n);
                H = gbd.calc.plainbearing.heatBalance(calculator(D, B, F, n));
                name = sprintf('%g x %g mm', D, B);
                tc.assertTrue(H.converged, name);
                tc.verifyEqual(p.h_min_um, H.hmin * 1e6, 'RelTol', 0.02, name);
                tc.verifyEqual(p.T_ex, H.T_ex, 'RelTol', 0.02, name);
                tc.verifyEqual(p.P_f_W, H.Pf, 'RelTol', 0.02, name);
                tc.verifyEqual(p.Q_Lmin, H.Q * 60000, 'RelTol', 0.02, name);
                tc.verifyEqual(p.Re, H.Re, 'RelTol', 0.02, name);
                tc.verifyEqual(p.Re_cr, H.Re_cr, 'RelTol', 0.02, name);
            end
        end

        function testLimitsAreTheCalculators(tc)
            % the limits the calculator shows for its defaults are those of the planet
            out = gbd.calc.plainbearing.compute(gbd.calc.defaults(gbd.calc.plainbearing.spec()));
            o = gbd.arch.stage.plainPlanet();
            p = gbd.arch.stage.plainPlanet(60, 40, 8000, 6000);
            tc.verifyEmpty(o.h_lim_um);
            tc.verifyEqual(p.h_lim_um, checkOf(out, 'hmin').limit);
            tc.verifyEqual(o.p_lim_MPa, checkOf(out, 'pbar').limit);
            tc.verifyEqual(o.T_lim_C, checkOf(out, 'temperature').limit);
        end

        function testEachCause(tc)
            ok = gbd.arch.stage.plainPlanet(60, 40, 8000, 6000);
            tc.verifyTrue(ok.ok);
            tc.verifyEmpty(ok.cause);
            why = @(varargin) gbd.arch.stage.plainPlanet(varargin{:}).cause;
            tc.verifyEqual(why(60, 40, 24000, 6000), 'pressure');
            tc.verifyEqual(why(60, 40, 8000, 6000, struct('T_lim_C', 71)), 'temperature');
            tc.verifyEqual(why(60, 40, 8000, 6000, struct('h_lim_um', 40)), 'film');
            tc.verifyEqual(why(60, 40, 8000, 6000, struct('F_st', 24000, 'n_st', 6600)), 'pressure');
            narrow = gbd.arch.stage.plainPlanet(100, 20, 1000, 6000);      % B/D outside the table
            tc.verifyFalse(narrow.ok);
            tc.verifyEqual(narrow.cause, 'film');
            tc.verifyTrue(any(strcmp(narrow.checks(:, 1), 'B/D')));
        end

        function testFilmLimitFollowsDiameterAndSpeed(tc)
            % the limit of each state is that of the table for its own sliding speed; a
            % given limit stands for all
            lim = @(p, q) p.checks{strcmp(p.checks(:, 1), q), 4};
            n = 29 / (pi * 0.08) * 60;                                 % 29 m/s, 31.9 at 1.1 n
            o = struct('F_st', [9000 9000], 'n_st', [1 1.1] * n);
            p = gbd.arch.stage.plainPlanet(80, 50, 8000, n, o);
            tc.verifyEqual(lim(p, 'h_min'), 9);
            tc.verifyEqual(p.st.k, 2);                                 % 12 µm at the overspeed
            tc.verifyEqual(lim(p, 'h_min,st'), 12);
            tc.verifyEqual(p.st.U, 31.9, 'RelTol', 1e-9);
            o.h_lim_um = 5;
            p = gbd.arch.stage.plainPlanet(80, 50, 8000, n, o);
            tc.verifyEqual([lim(p, 'h_min'), lim(p, 'h_min,st')], [5 5]);
            tc.verifyEqual(p.st.k, 1);                                 % the thinner film
        end

        function testTransientFilmAtBothSpeeds(tc)
            % the thinner of the two films is the one reported, that at the running speed
            % for a load the speed hardly changes and that at the overspeed for one it
            % does; each equals the bearing checked at that state alone. The pressure is
            % that of the larger load
            get = @(p, q) p.checks{strcmp(p.checks(:, 1), q), 2};
            for c = [11000 11200 1; 9000 16000 2]'
                o = struct('F_st', c(1:2)', 'n_st', [6000 6600]);
                p = gbd.arch.stage.plainPlanet(60, 40, 8000, 6000, o);
                h = zeros(1, 2);
                for k = 1:2
                    one = gbd.arch.stage.plainPlanet(60, 40, 8000, 6000, ...
                        struct('F_st', o.F_st(k), 'n_st', o.n_st(k)));
                    h(k) = get(one, 'h_min,st');
                    if k == c(3)
                        tc.verifyEqual(get(p, 'So_st'), get(one, 'So_st'));
                    end
                end
                [~, k] = min(h);
                tc.verifyEqual(k, c(3));
                tc.verifyEqual(p.st.k, k);
                tc.verifyEqual([p.st.F, p.st.n], [o.F_st(k), o.n_st(k)]);
                tc.verifyEqual(get(p, 'h_min,st'), min(h));
                tc.verifyEqual(get(p, 'p_m,st'), max(o.F_st) / 2400, 'RelTol', 1e-12);
            end
            % a state without a film decides, whichever it is
            for F = [1e6 11000; 11000 1e6]'
                p = gbd.arch.stage.plainPlanet(60, 40, 8000, 6000, struct('F_st', F', 'n_st', [6000 6600], 'p_lim_MPa', 1e3));
                tc.verifyFalse(p.ok);
                tc.verifyEqual(p.st.F, 1e6);
                tc.verifyTrue(isnan(get(p, 'h_min,st')));
            end
        end

        function testStepsOfTheFilmLimit(tc)
            % the speeds just above the steps of the table between two speeds, and there
            % only: each reads the higher limit
            steps = @gbd.calc.plainbearing.filmSteps;
            tc.verifyEqual(steps(0.5, 40), [1 3 10 30], 'RelTol', 1e-8);
            tc.verifyEqual(steps(29, 31.9), 30, 'RelTol', 1e-8);
            tc.verifySize(steps(11, 29), [1 0]);
            tc.verifySize(steps(9, 10), [1 0]);                        % the lower limit holds at the step itself
            tc.verifyNumElements(steps(10, 10.5), 1);                  % and the higher one just above it
            for U = [1 3 10 30]
                lim = @(u) gbd.calc.plainbearing.filmLimit(80, u);
                tc.verifyGreaterThan(lim(steps(0.9 * U, 1.1 * U)), lim(U));
            end
        end

        function testTransientFilmBetweenTheTwoSpeeds(tc)
            % 80 x 50 mm at 29 m/s: the film passes at the running speed and at the
            % overspeed, but between them the limit steps up at 30 m/s, just above which
            % it falls below the higher limit; the bearing no longer passes
            [D, B] = deal(80, 50);
            n = 29 / (pi * D) * 60000;
            [Fgear, Fc, K] = deal(20000, 3000, 1.15);                  % K F_gear = 23,000 N
            in = struct('K_over', K, 'overspeed', 1.1);
            ends = struct('F_st', hypot(K * Fgear, [1 1.1^2] * Fc), 'n_st', [1 1.1] * n);
            tc.assertTrue(gbd.arch.stage.plainPlanet(D, B, hypot(Fgear, Fc), n, ends).ok);
            o = gbd.arch.stage.plainStates(gbd.arch.stage.plainPlanet(), Fgear, Fc, n, D, in);
            tc.verifyEqual(o.n_st / n, [1, 30 / 29, 1.1], 'RelTol', 1e-8);
            tc.verifyEqual(o.F_st, hypot(K * Fgear, (o.n_st / n).^2 * Fc), 'RelTol', 1e-12);
            tc.verifyEmpty(o.F_lo);
            p = gbd.arch.stage.plainPlanet(D, B, hypot(Fgear, Fc), n, o);
            tc.verifyFalse(p.ok);
            tc.verifyEqual({p.cause, p.st.k, p.st.h_lim_um}, {'film', 2, 12});
            r = gbd.arch.select.reading(p.checks);
            tc.verifyEqual(r.name, 'h_min,st');
            tc.verifyEqual(r.margin, 0.973, 'AbsTol', 0.002);
        end

        function testLowerSpeedsOfAStage(tc)
            % a stage sized once for several speeds: its running film is checked from the
            % lowest one on, and so is the transient one; the rated film stays that of the
            % sizing speed. A roller bearing does not read the lowest speed
            in = struct('K_over', 1.25, 'overspeed', 1.1);
            [D, B, n] = deal(75, 60, 2600);                             % 10.2 m/s
            o = gbd.arch.stage.plainStates(gbd.arch.stage.plainPlanet(), 12000, 500, n, D, in, 0.95);
            U = pi * D * n / 60000;
            tc.verifyEqual(o.n_lo / n, [0.95, 10 / U], 'RelTol', 1e-8);
            tc.verifyEqual(o.F_lo, hypot(12000, (o.n_lo / n).^2 * 500), 'RelTol', 1e-12);
            tc.verifyEqual(o.n_st / n, [0.95, 10 / U, 1.1], 'RelTol', 1e-8);
            p = gbd.arch.stage.plainPlanet(D, B, hypot(12000, 500), n, o);
            get = @(p, q) p.checks{strcmp(p.checks(:, 1), q), 2};
            one = gbd.arch.stage.plainPlanet(D, B, p.lo.F, p.lo.n);
            tc.verifyEqual([get(p, 'h_min,lo'), p.lo.h_lim_um], [one.h_min_um, one.h_lim_um]);
            alone = gbd.arch.stage.plainPlanet(D, B, hypot(12000, 500), n);
            tc.verifyEqual([p.h_min_um, p.T_ex, p.P_f_W], [alone.h_min_um, alone.T_ex, alone.P_f_W]);
            tc.verifyEmpty(alone.lo);
            tc.verifyFalse(any(strcmp(alone.checks(:, 1), 'h_min,lo')));
            [in, set] = pt6a(31, 38, 107, 3);
            i1 = in.i_target / (1 + 107 / 31);
            sized = @(in, varargin) gbd.arch.stage.planetarySize(set, in.T_PT * i1, in.n_PT / i1, in, varargin{:});
            tc.verifyEqual(sized(in), sized(in, 0.9 * in.n_PT / i1));
            in.planet_bearing = 'plain';
            s = sized(in, 0.9 * in.n_PT / i1);
            tc.verifyGreaterThanOrEqual(s.brg.plain.lo.n / s.n_p_rel, 0.9 - 1e-12);
            s = sized(in);
            tc.verifyEmpty(s.brg.plain.lo);
        end

        function testStatesHoldTheFilmOverTheirRange(tc)
            % the states are enough: over the whole range of speeds, from the lowest one to
            % the overspeed, no film comes nearer to its limit than at one of them
            in = struct('K_over', 1.25, 'overspeed', 1.1);
            get = @(p, q) p.checks{strcmp(p.checks(:, 1), q), 2};
            for c = [80 50 29 16000 3000; 60 45 9.6 11000 2500; 75 60 10.2 14000 300; 50 40 27.5 8000 9000]'
                [D, B, Fgear, Fc] = deal(c(1), c(2), c(4), c(5));
                n = c(3) / (pi * D) * 60000;
                o = gbd.arch.stage.plainStates(gbd.arch.stage.plainPlanet(), Fgear, Fc, n, D, in, 0.96);
                p = gbd.arch.stage.plainPlanet(D, B, hypot(Fgear, Fc), n, o);
                for part = {'lo', 1, 1; 'st', in.K_over, in.overspeed}'
                    [q, K, top] = part{:};
                    least = get(p, ['h_min,' q]) / p.(q).h_lim_um;
                    if strcmp(q, 'lo')                                  % the rated state ends its range
                        least = min(least, p.h_min_um / p.h_lim_um);
                    end
                    for k = linspace(0.96, top, 60)
                        one = gbd.arch.stage.plainPlanet(D, B, hypot(K * Fgear, k^2 * Fc), k * n);
                        tc.verifyGreaterThanOrEqual(one.h_min_um / one.h_lim_um, least * (1 - 1e-6), ...
                            sprintf('%g mm, %s, k %g', D, q, k));
                    end
                end
            end
        end

        function testHotterOilThinsTheFilm(tc)
            % the inlet temperature is the design's: 70 °C without the input
            tc.verifyEqual(gbd.arch.stage.plainOptions(struct()).T_en, 70);
            o = gbd.arch.stage.plainOptions(struct('T_oil_in_C', 85));
            tc.verifyEqual(o.T_en, 85);
            cool = gbd.arch.stage.plainPlanet(60, 40, 8000, 6000);
            hot = gbd.arch.stage.plainPlanet(60, 40, 8000, 6000, o);
            tc.verifyLessThan(hot.h_min_um, cool.h_min_um);
            tc.verifyGreaterThan(hot.T_ex, cool.T_ex);
        end

        function testPrunedSearchIsExact(tc)
            % the search of a design, which skips what cannot change its choice, sizes the
            % same bearing as one that computes every module and diameter in full
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'study_t700');
            found = 0;
            missed = 0;
            for c = {1500, 7, 70; 1700, 12, 85; 4500, 7, 70}'
                [nc, plim, Ten] = c{:};
                S = reg.toStruct();
                S.planet_bearing = 'plain';
                S.p_plain_MPa = plim;
                S.T_oil_in_C = Ten;
                in = gbd.arch.baseInputs(S);
                for zs = 20:6:44
                    for zp = 25:12:49
                        for N = 3:4
                            set = struct('zs', zs, 'zp', zp, 'zr', zs + 2 * zp, 'N', N, ...
                                'gap', (zs + zp) * sin(pi / N) - (zp + 2));
                            if set.gap <= 0
                                continue
                            end
                            ns = nc * (2 + 2 * zp / zs);
                            Ts = in.P / (2 * pi * ns / 60);
                            s = gbd.arch.stage.plainPlanetarySize(set, Ts, ns, in);
                            want = unpruned(set, Ts, ns, in);
                            name = sprintf('%d/%d/%d at %g rpm', zs, zp, N, nc);
                            tc.verifyEqual(isempty(s), isempty(want), name);
                            if isempty(s)
                                missed = missed + 1;
                                continue
                            end
                            found = found + 1;
                            tc.verifyEqual([s.m, s.brg.D_or], [want.m, want.D], name);
                            tc.verifyTrue(isequaln(s.brg.plain.checks, want.plain.checks), name);
                        end
                    end
                end
            end
            tc.verifyGreaterThan(found, 10);
            tc.verifyGreaterThan(missed, 10);
        end

        function testSlowPlanetHasNoFilm(tc)
            p = gbd.arch.stage.plainPlanet(60, 40, 8000, 5);
            tc.verifyFalse(p.ok);
            tc.verifyEqual(p.cause, 'film');
            tc.verifyEqual(gbd.arch.select.reading(p.checks).name, 'So');
            tc.verifyTrue(isnan(p.h_min_um));
            tc.verifyFalse(gbd.arch.stage.plainPlanet(60, 40, 8000, 0).ok);
        end

        function testNoSilentPass(tc)
            % over the loads, speeds, clearances and inlet temperatures: a bearing passes
            % only with a film, and one that does not pass names a check that fails
            for F = [10 1e3 1e4 1e5]
                for n = [1 100 5e3 2e4 1e5]
                    for psi = [3e-4 1.5e-3 5e-3]
                        for T = [0 70 140]
                            p = gbd.arch.stage.plainPlanet(60, 40, F, n, struct('psi', psi, 'T_en', T));
                            name = sprintf('%g N, %g rpm, %g, %g °C', F, n, psi, T);
                            if p.ok
                                tc.verifyTrue(all(isfinite([p.h_min_um p.T_ex p.P_f_W])), name);
                                tc.verifyEmpty(p.cause, name);
                            else
                                tc.verifyLessThan(gbd.arch.select.reading(p.checks).margin, 1, name);
                                tc.verifyNotEmpty(p.cause, name);
                            end
                        end
                    end
                end
            end
        end

        function testStageWithPlainPlanets(tc)
            % a second stage for the PT6A's power and speeds, slow enough for the pressure;
            % its gears are those of gbd.arch.stage.planetStage
            [in, set] = pt6a(31, 38, 107, 3);
            i1 = in.i_target / (1 + 107 / 31);
            Ts = in.T_PT * i1;
            ns = in.n_PT / i1;
            [s, why] = gbd.arch.stage.plainPlanetarySize(set, Ts, ns, in);
            tc.assertNotEmpty(s, sprintf('%s', reasonOf(why)));
            tc.verifyEmpty(why);
            r = gbd.arch.stage.planetStage(set.zs, set.zp, set.zr, set.N, s.m, s.b, Ts, ns, in);
            same = setdiff(fieldnames(r), {'brg', 'm_planet', 'bearing_ok'});
            for f = same'
                tc.verifyEqual(s.(f{1}), r.(f{1}), f{1});
            end
            tc.verifyEqual(fieldnames(s), fieldnames(r));
            tc.verifyTrue(s.bearing_ok);

            % no field of a roller bearing
            b = s.brg;
            tc.verifyEqual(sort(fieldnames(b)), sort({'kind'; 'D_or'; 'd_pin'; 'L_w'; 'F_gear'; ...
                'F_c'; 'P100'; 'plain'}));
            tc.verifyEqual(b.kind, 'plain');
            tc.verifyEqual(b.F_gear, r.brg.F_gear, 'RelTol', 1e-12);
            tc.verifyEqual(b.L_w, r.brg.L_w);

            % the mass and the centrifugal load by hand, and the choice among the diameters
            mass = 7.85e-6 * pi / 4 * (s.dp^2 - b.D_or^2) * s.b;
            tc.verifyEqual(s.m_planet, mass, 'RelTol', 1e-12);
            tc.verifyEqual(b.F_c, mass * (s.ds + s.dp) / 2000 * (2 * pi * s.n_c / 60)^2, 'RelTol', 1e-12);
            tc.verifyEqual(b.P100, hypot(b.F_gear, b.F_c), 'RelTol', 1e-12);
            tc.verifyTrue(any(abs(b.D_or / r.brg.D_or - (0.6:0.1:1)) < 1e-12));
            p = b.plain;
            tc.verifyTrue(p.ok);
            tc.verifyEqual(p.pbar, b.P100 / (b.D_or * b.L_w), 'RelTol', 1e-12);
            tc.verifyTrue(any(strcmp(p.checks(:, 1), 'h_min,st')));
        end

        function testFastPt6StagePasses(tc)
            % the published first stage of the PT6A, 33,000 rpm: a design, or a cause with
            % a reading that fails
            [in, set] = pt6a(27, 45, 117, 3);
            [s, why] = gbd.arch.stage.plainPlanetarySize(set, in.T_PT, in.n_PT, in);
            if isempty(s)
                tc.verifyTrue(ismember(why.cause, {'film', 'pressure', 'temperature'}), reasonOf(why));
                tc.verifyLessThan(why.reading.margin, 1);
                tc.verifyTrue(isfinite(why.reading.value));
            else
                tc.verifyTrue(s.gears_ok && s.bearing_ok);
                tc.verifyEmpty(why);
            end
        end

        function testTheCauseIsTheNearestOfAllDiameters(tc)
            % the reading of a stage that does not pass is the best, over every module and
            % diameter, of the governing check of the bearing there
            [in, set] = pt6a(27, 45, 117, 3);
            in.modules = [2 2.5];
            [s, why] = gbd.arch.stage.plainPlanetarySize(set, in.T_PT, in.n_PT, in);
            tc.assertEmpty(s);
            nearest = 0;
            for m = in.modules
                t = gbd.arch.stage.planetStage(27, 45, 117, 3, m, ceil(in.psi2 * 27 * m), in.T_PT, in.n_PT, in);
                for D = (0.6:0.1:1) * t.brg.D_or
                    F_c = 7.85e-6 * pi / 4 * (t.dp^2 - D^2) * t.b * 36 * m / 1000 * (2 * pi * t.n_c / 60)^2;
                    o = gbd.arch.stage.plainStates(struct(), t.brg.F_gear, F_c, t.n_p_rel, D, in);
                    p = gbd.arch.stage.plainPlanet(D, 0.8 * t.b, hypot(t.brg.F_gear, F_c), t.n_p_rel, o);
                    tc.verifyFalse(p.ok);
                    nearest = max(nearest, gbd.arch.select.reading(p.checks).margin);
                end
            end
            tc.verifyEqual(why.reading.margin, nearest, 'RelTol', 1e-12);
        end

        function testTheLimitThatStandsAloneInTheWay(tc)
            % a set of the PT6A's first stage at the 100 °C of general machinery: the
            % reading nearest to passing need not be the obstacle. only names it: lifting
            % that limit alone to its reading lets the set pass, lifting the pressure limit
            % alone to the end of its input does not
            [in, set] = pt6a(33, 54, 141, 3);
            in.modules = [1.25 1.375 1.5 1.75 in.modules];
            in.T_oil_out_C = 100;
            [s, why] = gbd.arch.stage.plainPlanetarySize(set, in.T_PT, in.n_PT, in);
            tc.assertEmpty(s);
            r = why.only.temperature;
            tc.assertNotEmpty(r);
            tc.verifyEqual({r.name, r.op, r.limit}, {'T_ex', '<=', 100});
            tc.verifyGreaterThan(r.value, 100);
            tc.verifyEmpty(why.only.pressure);
            in.T_oil_out_C = r.value;
            tc.verifyNotEmpty(gbd.arch.stage.plainPlanetarySize(set, in.T_PT, in.n_PT, in));
            in.T_oil_out_C = r.value - 0.1;
            tc.verifyEmpty(gbd.arch.stage.plainPlanetarySize(set, in.T_PT, in.n_PT, in));
            in.T_oil_out_C = 100;
            in.p_plain_MPa = 20;
            tc.verifyEmpty(gbd.arch.stage.plainPlanetarySize(set, in.T_PT, in.n_PT, in));
        end

        function testTheMessageNamesTheRealObstacle(tc)
            % the causes of a run: the pressure is the most frequent cause, but the outlet
            % temperature alone keeps two sets out. The message says so, with the input to
            % raise, and that a higher pressure alone does not help; when no set fails on
            % one limit alone, that no single limit is enough
            read = @(name, value, limit, unit) gbd.arch.select.reading({name, value, '<=', limit, unit});
            none = struct('film', [], 'pressure', [], 'temperature', []);
            why = @(T) struct('cause', 'pressure', 'reading', read('p_m', 7.5, 7, 'MPa'), 'only', T);
            hot = none;
            hot.temperature = read('T_ex', 103, 100, '°C');
            hotter = none;
            hotter.temperature = read('T_ex', 100.812, 100, '°C');
            c = countOf({why(hot), why(none), why(hotter)});
            tc.verifyEqual(c.stage_temperature.only.n, 2);
            tc.verifyEqual(c.stage_pressure.only.n, 0);
            [tr, en] = gbd.arch.select.causes('M4', c, [2.566 10]);
            % the real obstacle first, then the most frequent cause and that its limit alone
            % does not help
            tc.verifySubstring(en, ['valid design. In the stage, 2 combinations of tooth counts pass every other ' ...
                'check and fail only on the outlet temperature of the oil. At best it is 100.82 °C, the limit is ' ...
                '100 °C. A higher value of “Plain bearing oil outlet limit” may lead to a design.']);
            tc.verifySubstring(extractAfter(en, 'Most frequent cause: '), ...
                'A higher value of “Plain bearing pressure limit” alone is not enough.');
            tc.verifySubstring(tr, 'Kademede 2 diş sayısı bileşimi diğer bütün kontrolleri geçiyor');
            tc.verifyFalse(contains(en, 'nearest to the limit'));
            [~, en] = gbd.arch.select.causes('M4', countOf({why(hot)}), [2.566 10]);
            tc.verifySubstring(en, '1 combination of tooth counts passes');
            [tr, en] = gbd.arch.select.causes('M4', countOf({why(none)}), [2.566 10]);
            tc.verifySubstring(en, gbd.ui.str('cause_only_none', 'en'));
            tc.verifySubstring(tr, gbd.ui.str('cause_only_none', 'tr'));
        end

        function testGapAndGearsAsWithRollers(tc)
            [in, set] = pt6a(27, 45, 117, 3);
            in.post_gap_min = 1000;
            [s, why] = gbd.arch.stage.plainPlanetarySize(set, in.T_PT, in.n_PT, in);
            [~, roller] = gbd.arch.stage.planetarySize(set, in.T_PT, in.n_PT, in);
            tc.verifyEmpty(s);
            tc.verifyEqual(why, roller);
            in = pt6a(27, 45, 117, 3);
            [s, why] = gbd.arch.stage.plainPlanetarySize(set, 1e6, in.n_PT, in);
            [~, roller] = gbd.arch.stage.planetarySize(set, 1e6, in.n_PT, in);
            tc.verifyEmpty(s);
            tc.verifyEqual(why.cause, 'gears');
            tc.verifyEqual(why, roller);
        end

        function testFastEnoughForTheSearch(tc)
            % the search calls the bearing tens of thousands of times
            o = struct('F_st', [11000 11200], 'n_st', [16000 17600]);
            f = @() gbd.arch.stage.plainPlanet(60, 35, 8000, 16000, o);
            f();
            tc.verifyLessThan(timeit(f), 2e-2);       % only a runaway trips it
        end

    end
end

% ---------------------------------------------------------------- helpers

function p = isothermal(D, B, So)
% The bearing D x B at the Sommerfeld number So: an oil of one viscosity.
o = gbd.arch.stage.plainPlanet();
o.oil.T = [0; 1000];
o.oil.eta = [0.01; 0.01];
n = 6000;
F = So * D * B * 1e-6 * 0.01 * 2 * pi * n / 60 / o.psi^2;
p = gbd.arch.stage.plainPlanet(D, B, F, n, o);
end

function q = calculator(D, B, F, n)
% The bearing of plainPlanet's default options as the calculator's heat balance takes it.
o = gbd.arch.stage.plainPlanet();
q = struct('D', D / 1000, 'B', B / 1000, 'psi', o.psi, 'alphaB', o.alphaB, 'alphaJ', o.alphaJ, ...
    'F', F, 'omegaJ', 0, 'omegaB', 2 * pi * n / 60, 'omegaF', 0, 'feed', 'force_feed', ...
    'T', o.oil.T, 'eta', o.oil.eta, 'rho', o.oil.rho, 'rhoc', o.oil.rhoc, 'Ten', o.T_en, ...
    'pen', o.p_en * 1e6, 'dL', o.dL_mm / 1000);
end

function [in, set] = pt6a(zs, zp, zr, N)
% The inputs of the PT6A example, with roller planet bearings and the modules from 2 mm
% (the tests call the sizing of either bearing themselves), and a tooth set of one of its
% stages.
reg = gbd.params.Registry();
gbd.lib.applyExample(reg, 'pt6a_1971');
reg.set('planet_bearing', 'roller');
reg.set('m_min_mm', 2);
in = gbd.arch.baseInputs(reg.toStruct());
set = struct('zs', zs, 'zp', zp, 'zr', zr, 'N', N, 'gap', (zs + zp) * sin(pi / N) - (zp + 2));
end

function best = unpruned(set, Ts, ns, in)
% The smallest module and, at it, the diameter of least loss that passes, every bearing
% computed in full; [] when none passes.
best = [];
o = gbd.arch.stage.plainOptions(in);
for m = in.modules
    if m * set.gap < in.post_gap_min
        continue
    end
    b = ceil(in.psi2 * min(set.zs, set.zp) * m);
    t = gbd.arch.stage.planetStage(set.zs, set.zp, set.zr, set.N, m, b, Ts, ns, in);
    if ~t.gears_ok
        continue
    end
    F_gear = 4000 * Ts / set.N * in.Kgam(in.N_list == set.N) / t.ds;
    for D = [0.6 0.7 0.8 0.9 1] * t.brg.D_or
        F_c = in.rho_steel * pi / 4 * (t.dp^2 - D^2) * b * (t.ds + t.dp) / 2000 * (2 * pi * t.n_c / 60)^2;
        U = pi * D / 60000 * t.n_p_rel;                 % both ends and above each step of the limit
        k = [1, [1 3 10 30] / U * (1 + 1e-9), in.overspeed];
        k = k(k >= 1 & k <= in.overspeed);
        o.F_st = hypot(in.K_over * F_gear, k.^2 * F_c);
        o.n_st = k * t.n_p_rel;
        p = gbd.arch.stage.plainPlanet(D, in.brg_Lw_ratio * b, hypot(F_gear, F_c), t.n_p_rel, o);
        if p.ok && (isempty(best) || p.P_f_W < best.plain.P_f_W)
            best = struct('m', m, 'D', D, 'plain', p);
        end
    end
    if ~isempty(best)
        return
    end
end
end

function c = countOf(whys)
% The count of the causes of a run of one stage whose sets stop for the reasons whys.
c = gbd.arch.select.countCause({'stage_film', 'stage_pressure', 'stage_temperature'});
for w = whys
    c = gbd.arch.select.countCause(c, ['stage_' w{1}.cause], w{1}.reading);
    c = gbd.arch.select.countOnly(c, 'stage', w{1});
end
end

function t = reasonOf(why)
% The cause why in words, for a diagnostic.
t = '';
if ~isempty(why)
    r = why.reading;
    t = sprintf('%s: %s = %.4g %s, limit %.4g', why.cause, r.name, r.value, r.unit, r.limit);
end
end
