classdef HeatCalcTest < matlab.unittest.TestCase
    %HEATCALCTEST The heat treatment: the case depth by module and by load, the carburizing
    %   time, the calculator (gbd.calc.heat) and the treatment of every part of the designs
    %   (gbd.prod.heat). The needed depths are those of a separate Python
    %   calculation.

    methods (Test)

        % ---- the relations
        function testWindowOfAModule(tc)
            [lo, hi, opt] = gbd.prod.caseWindow('carburize', 2);
            tc.verifyEqual([lo, hi, opt], [0.4611, 0.7268, 0.30], 'AbsTol', 1e-3);
            [lo, hi] = gbd.prod.caseWindow('carburize', 3);
            tc.verifyEqual([lo, hi], [0.6128, 0.9345], 'AbsTol', 1e-3);
            % the upper limits of ISO 6336-5: 0.4 modules, 6 mm; its optimum on both sides of 10
            [~, hi] = gbd.prod.caseWindow('carburize', 1);
            tc.verifyEqual(hi, 0.4, 'AbsTol', 1e-12);
            [~, hi, opt] = gbd.prod.caseWindow('carburize', 80);
            tc.verifyEqual([hi, opt], [6, NaN]);
            [~, ~, opt] = arrayfun(@(m) gbd.prod.caseWindow('carburize', m), [1.9, 10, 10 + 1e-9]);
            tc.verifyEqual(opt, [NaN, 1.5, 1.5], 'AbsTol', 1e-6);
            [lo, hi, opt, deep] = gbd.prod.caseWindow('nitride', 7);
            tc.verifyEqual([lo, hi, opt, deep], [0.1, 0.6, NaN, 1]);
            [~, ~, ~, deep] = arrayfun(@(m) gbd.prod.caseWindow('nitride', m), [2.75, 4, 5]);
            tc.verifyEqual(deep, [0.6, 0.8, 1], 'AbsTol', 1e-12, 'Sitzmann 2022: 1.0 mm at module 5');
            [lo, hi] = gbd.prod.caseWindow('carburize', NaN);
            tc.verifyEqual([lo, hi], [NaN, NaN]);
        end

        function testWindowHoldsTheEarlierChoice(tc)
            % 0.5 to 0.7 mm on the module 2 gears of the T700 example
            [lo, hi] = gbd.prod.caseWindow('carburize', 2);
            tc.verifyTrue(lo <= 0.5 && 0.7 <= hi);
        end

        function testNeededDepth(tc)
            % pinion of the first stage and ring at the limit torque
            E = 206e3 / (2 * (1 - 0.3^2));
            [d, z, b] = gbd.prod.neededDepth([1033.81465171, 786.169346833], [9.10171790758, 18.3648133056], E, 2);
            tc.verifyEqual(d, [0.26137, 0.40104], 'AbsTol', 1e-5);
            tc.verifyEqual(b, [0.1662647629, 0.2551154657], 'RelTol', 1e-8);
            tc.verifyEqual(z, 0.786 * b, 'RelTol', 1e-12);
        end

        function testNasaCycle(tc)
            % NASA/TM-2007-214914, Table 2: 1172 K for 8 h, the case 0.038 in deep
            x = gbd.prod.carburizeDepth(8, 1172, 1.0, 0.10);
            tc.verifyEqual(x, 0.794, 'AbsTol', 1e-3);
            tc.verifyLessThan(abs(x / (0.038 * 25.4) - 1), 0.20);
            tc.verifyLessThan(x, 0.038 * 25.4);             % the page says the model lies below
            tc.verifySubstring(gbd.ui.str('heat_scope_1', 'en'), '0.79 mm');
            tc.verifySubstring(gbd.ui.str('heat_scope_1', 'tr'), '0,97 mm');
        end

        function testTimeAndDepthAreInverse(tc)
            tc.verifyEqual(gbd.prod.carburizeTime(0.65, 1172, 1.0, 0.10), 5.365, 'AbsTol', 2e-3);
            for x = [0.2 0.65 2]
                t = gbd.prod.carburizeTime(x, 1200, 0.8, 0.17);
                tc.verifyEqual(gbd.prod.carburizeDepth(t, 1200, 0.8, 0.17), x, 'RelTol', 1e-12);
            end
        end

        function testOutsideTheTemperatureRange(tc)
            for T = [1073, 1273.5]
                tc.verifyEqual(gbd.prod.carburizeTime(0.6, T, 1.0, 0.1), NaN);
                tc.verifyEqual(gbd.prod.carburizeDepth(5, T, 1.0, 0.1), NaN);
            end
            tc.verifyTrue(all(isfinite(gbd.prod.carburizeTime(0.6, 273.15 + 800, 1.0, 0.1))));
            tc.verifyTrue(isfinite(gbd.prod.carburizeTime(0.6, 273.15 + 1000, 1.0, 0.1)));
            tc.verifyEqual(gbd.prod.carburizeTime(0.6, 1200, 0.4, 0.1), NaN);        % never 0.40 %
            tc.verifyEqual(gbd.prod.carburizeTime(0.6, 1200, 1.0, 0.45), NaN);       % there already
        end

        function testHardnessTable(tc)
            tc.verifyEqual(gbd.prod.hrcToHv([20 58 60 61 68]), [238 653 697 720 940]);
            tc.verifyEqual(gbd.prod.hrcToHv(61.5), 733);
            % between the points it keeps: the values of the source, and halfway between two of them
            tc.verifyEqual(gbd.prod.hrcToHv([24 27 30 35 40 43 47 50 52 55 57 60 62]), ...
                [260 279 302 345 392 423 471 513 544 595 633 697 746], 'AbsTol', 1e-9);
            tc.verifyEqual(gbd.prod.hrcToHv([34.5 60.5]), [340.5 708.5], 'AbsTol', 1e-9);
            tc.verifyEqual(gbd.prod.hrcToHv([NaN 58]), [NaN 653]);
            for h = [19.9 68.1]
                tc.verifyError(@() gbd.prod.hrcToHv(h), 'gbd:prod:hrc');
            end
            % the pages that convert a typed hardness stay inside: the lowest core and the hardest steel
            [H, X] = deal(gbd.calc.heat.spec(), gbd.calc.special.spec());
            s = [H.inputs(strcmp({H.inputs.id}, 'core_HRC')), X.inputs(ismember({X.inputs.id}, {'gear_HRC', 'brg_HRC'}))];
            tc.verifyEqual(numel(s), 3);
            tc.verifyTrue(all(isfinite(gbd.prod.hrcToHv([s.lo, s.hi]))));
            for id = {'p53', 'c9310', 'm50', 's52100'}
                r = gbd.calc.special.hotSteel(id{1}, 50, 20:538);                      % as soft as the page lets a tooth be
                tc.verifyTrue(any(isfinite(r)) && all(r(isfinite(r)) > 0));
            end
        end

        function testTipThickness(tc)
            % by hand, z 37, m 2: s = da (pi/(2 z) + inv 20° - inv alpha_a), cos alpha_a = db/da
            inv = @(a) tan(a) - a;
            G = struct('z', 37, 'mn', 2, 'alpha_n', 20, 'beta', 0, 'x', 0, 'da', 78, 'internal', false);
            s = 78 * (pi / 74 + inv(deg2rad(20)) - inv(acos(74 * cosd(20) / 78)));
            tc.verifyEqual(gbd.prod.tipThickness(G), s, 'RelTol', 1e-12);
            tc.verifyEqual(s, 1.51, 'AbsTol', 5e-3);
            % helical and internal, against the gear pair calculator
            pair = struct('z1', 31, 'z2', 110, 'mn', 2, 'alpha_n', 20, 'beta', 15, 'b', 52, 'x1', 0, 'x2', 0, ...
                'internal', false, 'haP', 1, 'hfP', 1.25, 'rhofP', 0.38, 'aw', [], 'da1', [], 'da2', []);
            H = gbd.calc.gearpair.geometry(pair);
            G = struct('z', 31, 'mn', 2, 'alpha_n', 20, 'beta', 15, 'x', 0, 'da', H.da1, 'internal', false);
            tc.verifyEqual(gbd.prod.tipThickness(G), H.s_an1, 'RelTol', 1e-9);
            [pair.z1, pair.z2, pair.beta, pair.internal] = deal(37, 119, 0, true);
            H = gbd.calc.gearpair.geometry(pair);
            G = struct('z', 119, 'mn', 2, 'alpha_n', 20, 'beta', 0, 'x', 0, 'da', H.da2, 'internal', true);
            tc.verifyEqual(gbd.prod.tipThickness(G), H.s_an2, 'RelTol', 1e-9);
        end

        % ---- the calculator
        function testBasics(tc)
            bad = struct('field', {'mn_mm', 'san_mm', 'p0_MPa', 'surf_HV', 'Tc_C', 'heat_process', 'dlo_mm', 'mn_mm'}, ...
                'value', {[], NaN, 1, Inf, 1100, 'boron', 11, 0}, ...
                'set', {[], [], [], [], [], [], [], struct('heat_process', 'nitride')});
            verifyCalcBasics(tc, gbd.calc.heat.spec(), @gbd.calc.heat.compute, bad);
        end

        function testDefaultsByHand(tc)
            % module 2: from 0.47 to 0.72 mm; 0.15 mm of stock may be a fifth of the layer the
            % furnace leaves, which raises the least depth to 0.60 mm. 0.75 mm at 927 °C from
            % 0.10 to 0.80 % carbon: D = 16.2e-6 exp(-137800/(8.314 1200.15)) = 1.629e-11 m²/s,
            % erfinv(4/7) = 0.5598, t = (0.75e-3/(2 0.5598))²/D = 7.65 h
            out = run();
            tc.verifyEqual(out.headline.value, 0.60, 'AbsTol', 1e-12);
            tc.verifyEqual([rowValue(out, 'depth_hi'), rowValue(out, 'before_lo'), rowValue(out, 'before_hi')], ...
                [0.72, 0.75, 0.87], 'AbsTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'time'), 7.65, 'AbsTol', 0.02);
            tc.verifyEqual(rowValue(run('stock_mm', 0.11), 'before_lo'), 0.58, 'AbsTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'need'), 2 * 0.786 * 2 * 1200 * 7 / 113186.8132, 'RelTol', 1e-6);
            tc.verifySubstring(out.summary_tr, 'yaklaşık 7,7 saat');
            tc.verifySubstring(out.summary_en, 'both treatments give it');
            % the limits of the drawing are kept as they are
            out = run('dlo_mm', 0.5, 'dhi_mm', 0.7);
            tc.verifyEqual([out.headline.value, rowValue(out, 'depth_hi')], [0.5, 0.7]);
            tc.verifyEqual(out.headline.state, 'pass');
            out = run('dlo_mm', 0.7, 'dhi_mm', 0.5);
            tc.verifyEqual({out.warnings.code}, {'heat_order'});
        end

        function testChoiceBetweenTheProcesses(tc)
            % a load that asks for 0.7 mm: above nitriding, within the window of module 3
            R = 0.7 * 113186.8132 / (2 * 0.786 * 2 * 1200);
            out = run('heat_process', 'nitride', 'mn_mm', 3, 'san_mm', 2.2, 'R_mm', R);
            c = checkOf(out, 'depth_load');
            tc.verifyEqual(c.state, 'finding');
            tc.verifyEqual(c.limit, 0.7, 'AbsTol', 1e-6);
            tc.verifySubstring(c.reason_tr, 'bu yük en az 0,7 mm ister');
            tc.verifySubstring(out.summary_tr, 'yalnız sementasyon uyar');
            w = warningsOn(out, 'heat_process');
            tc.verifyEqual({w.code}, {'heat_load'});
            tc.verifySubstring(w.action_en, 'Choose carburizing');
            out = run('mn_mm', 3, 'san_mm', 2.2, 'R_mm', R);
            tc.verifyEqual(out.headline.state, 'pass');
            tc.verifyEqual(out.headline.value, 0.70, 'AbsTol', 1e-9);
            % a small tooth under a large load: nitriding only, or nothing
            out = run('mn_mm', 1, 'san_mm', 0.8, 'R_mm', 0.5 / 0.7 * R);
            tc.verifySubstring(out.summary_en, 'only nitriding suits');
            tc.verifySubstring(warningsOn(out, 'heat_process').action_en, 'Choose nitriding');
            out = run('mn_mm', 1, 'san_mm', 0.8, 'R_mm', R);
            tc.verifySubstring(out.summary_en, 'Neither is enough');
            tc.verifyNotEmpty(warningsOn(out, 'p0_MPa'));
        end

        function testDeepNitridingIsAFinding(tc)
            out = run('heat_process', 'nitride', 'dhi_mm', 0.8);
            c = checkOf(out, 'depth_high');
            tc.verifyEqual(c.state, 'finding');
            tc.verifySubstring(c.reason_tr, 'derin nitrürleme');
            tc.verifyEqual({warningsOn(out, 'dhi_mm').code}, {'heat_thick'});
            out = run('heat_process', 'nitride', 'dhi_mm', 0.6);
            tc.verifyEqual(checkOf(out, 'depth_high').state, 'pass');
            tc.verifyFalse(any(ismember({'stock', 'before_lo', 'time'}, {out.rows.id})), 'no grinding, no time');
        end

        function testALoadThatAsksForMoreGetsDeepNitriding(tc)
            % the depth the load asks for is in proportion to the pressure
            out = run('heat_process', 'nitride');
            unit = gbd.calc.defaults(gbd.calc.heat.spec()).p0_MPa / out.rows(strcmp({out.rows.id}, 'need')).value;
            at = @(mn, need) run('heat_process', 'nitride', 'mn_mm', mn, 'p0_MPa', need * unit);
            out = at(4, 0.7);
            c = checkOf(out, 'depth_high');
            tc.verifyEqual({c.state, checkOf(out, 'depth_load').state}, {'pass', 'pass'});
            tc.verifyEqual(c.limit, 0.8, 'AbsTol', 1e-12);
            tc.verifySubstring(c.reason_en, 'deep nitriding');
            c = checkOf(at(4, 0.85), 'depth_load');             % deeper than tests have shown
            tc.verifyEqual(c.state, 'finding');
            tc.verifyEqual([c.value, c.limit], [0.8, 0.85], 'AbsTol', 1e-9);
            c = checkOf(at(2.75, 0.63), 'depth_load');          % too deep for such small teeth
            tc.verifyEqual(c.state, 'finding');
            tc.verifyEqual([c.value, c.limit], [0.6, 0.63], 'AbsTol', 1e-9);
        end

        function testTheWarningNamesTheLimitThatWasEntered(tc)
            out = run('dhi_mm', 0.3);                       % the least depth follows it down
            tc.verifyEqual(checkOf(out, 'depth_low').state, 'finding');
            % 0.15 mm of stock are then too much as well
            tc.verifyEqual({out.warnings.field}, {'dhi_mm', 'stock_mm'});
            out = run('dlo_mm', 0.8);                       % the largest depth follows it up
            tc.verifyEqual(checkOf(out, 'depth_high').state, 'finding');
            tc.verifyEqual({out.warnings.field}, {'dlo_mm'});
        end

        function testProposalStaysInsideTheWindow(tc)
            % whatever the module and the load, what the app proposes itself is a finding only
            % when the load or the tooth tip leaves no depth
            for mn = [0.5 0.73 1 1.6 2 3.3 8 25 40]
                for share = [0.1 0.5 0.999 1]
                    for process = {'carburize', 'nitride'}
                        [~, hi] = gbd.prod.caseWindow(process{1}, mn);
                        q = struct('process', process{1}, 'contact', 'tooth', 'quality', 'MQ', 'mn', mn, ...
                            'san', 0.75 * mn, ...
                            'p0', 1200, 'R', share * hi * 113186.8132 / (2 * 0.786 * 2 * 1200), 'E', 113186.8132, 'k', 2, ...
                            'HV', 700, 'core', 35, 'depth_lo', [], 'depth_hi', [], 'stock', 0, 'T_C', 927, 'Cs', 0.8, ...
                            'C0', 0.1, 'why', {{}});
                        D = gbd.prod.caseDesign(q);
                        tc.verifyFalse(any(strcmp({D.checks.state}, 'finding') & ~strcmp({D.checks.id}, 'tip_through')), ...
                            sprintf('%s m %g share %g', process{1}, mn, share));
                        tc.verifyLessThanOrEqual(D.depth_lo, D.depth_hi);
                    end
                end
            end
        end

        % ---- the designs
        function testStudyGears(tc)
            % every gear of every architecture: its set passes with the depth the app proposes
            for arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
                res = designCase(arch{1});
                sets = gbd.calc.heat.designSets(res);
                tc.verifyNumElements(sets, 2 * numel(gbd.arch.parts(res).meshes), arch{1});
                S = gbd.calc.heat.spec();
                for s = sets
                    in = withSet(S, s);
                    if strcmp(in.heat_process, 'nitride')
                        in.surf_HV = 850;
                    end
                    out = gbd.calc.heat.compute(in);
                    gbd.calc.validateOut(out, S);
                    tc.verifyEqual(out.headline.state, 'pass', [arch{1} ' ' s.label_en ': ' strjoin({out.warnings.msg_en})]);
                end
            end
            % the pinion of the study against the same relations written out here
            m = gbd.arch.parts(designCase('M1')).meshes(1);
            sets = gbd.calc.heat.designSets(designCase('M1'));
            r = [m.ref.g.d1, m.ref.g.d2] / 2 * sin(m.ref.g.alpha_t);
            tc.verifyEqual(sets(1).values.R_mm, prod(r) / sum(r) / cos(m.ref.g.beta_b), 'RelTol', 1e-12);
            tc.verifyEqual(sets(1).values.p0_MPa, m.ref.r.Z_B * m.ref.r.sigma_H * sqrt(1.375 / 1.25), 'RelTol', 1e-12);
            tc.verifyEqual(sets(1).values.E_GPa, 206, 'AbsTol', 0.1);
            tc.verifyEqual({sets(end).values.heat_process, sets(end).values.heat_quality}, {'nitride', 'MQ'});
        end

        function testEveryPartOfEveryDesign(tc)
            % each made part gets a treatment with its reason, its numbers and its effect
            F = fieldnames(gbd.prod.shape('heat')).';
            for arch = {'M0', 'M1', 'M2', 'M4'}
                res = designCase(arch{1});
                for p = gbd.cad.partPlan(res).parts
                    what = [arch{1} ' ' p.id];
                    if strcmp(p.make_buy, 'buy')
                        tc.verifyEmpty(gbd.prod.heat(p, []), what);
                        continue
                    end
                    g = gbd.prod.grade(gbd.prod.defaultGrade(p));
                    h = gbd.prod.heat(p, g, struct('res', res));
                    tc.verifyEqual(fieldnames(h).', F, what);
                    tc.verifyEqual(h.process, g.heat_class, what);
                    tc.verifyTrue(all(strcmp({h.checks.state}, 'pass')), [what ': ' strjoin({h.checks.reason_en})]);
                    tc.verifyEqual({h.checks([1 end]).id}, {'process', 'distortion'}, what);
                    if any(strcmp(h.process, {'carburize', 'nitride'}))
                        tc.verifyTrue(h.depth_lo > 0 && h.depth_lo < h.depth_hi, what);
                        tc.verifyEqual([h.before_lo, h.before_hi], [h.depth_lo, h.depth_hi] + h.stock, what);
                    end
                    tc.verifyEqual(isfinite(h.time_h), strcmp(h.process, 'carburize'), what);
                    readable(tc, h, what);
                end
            end
        end

        function testFixtureParts(tc)
            % the parts of the plan the other tests start from, without a design
            state = struct('gear', 'not_evaluated', 'ring', 'not_evaluated', 'pin', 'not_evaluated');
            for it = prodFixture().items
                if strcmp(it.part.make_buy, 'buy')
                    tc.verifyEmpty(gbd.prod.heat(it.part, it.grade));
                    continue
                end
                h = gbd.prod.heat(it.part, gbd.prod.grade(gbd.prod.defaultGrade(it.part)));
                tc.verifyEqual(h.process, it.heat.process, it.part.id);
                readable(tc, h, it.part.id);
                if isfield(state, it.part.kind)             % the load is not known, and it says so
                    c = h.checks(strcmp({h.checks.id}, 'depth_load'));
                    tc.verifyEqual(c.state, 'not_evaluated', it.part.id);
                    tc.verifySubstring(c.reason_tr, 'yükü bilinmiyor');
                end
            end
            Q = prodFixture();
            h = gbd.prod.heat(Q.items(1).part, gbd.prod.grade('P53'));
            tc.verifyEqual({h.iso_grade, h.limit_HV, h.stock}, {'MQ', [550 550], 0.11});
            tc.verifyEqual([h.depth_lo, h.depth_hi], [0.47, 0.72], 'AbsTol', 1e-12);
            tc.verifySubstring(h.source_en, 'quality MQ');
            h = gbd.prod.heat(Q.items(2).part, gbd.prod.grade('N13'));
            % the core of 32Cr3Mo1V (39-43 HRC, 382-423 HV) and 50 HV, in tens
            tc.verifyEqual({h.limit_HV, h.stock, h.time_h}, {[430 470], 0, NaN});
            h = gbd.prod.heat(Q.items(4).part, gbd.prod.grade('M50NiL'));
            tc.verifyEqual([h.depth_lo, h.depth_hi, h.before_lo], [1.0, 1.5, 1.15], 'AbsTol', 1e-12);
            tc.verifyEmpty(h.iso_grade);
            tc.verifyFalse(contains(h.source_en, 'Errichello'), 'a pin has no depth range of teeth');
        end

        function testOptionsOfAPart(tc)
            Q = prodFixture();
            planet = Q.items(1).part;
            shaft = Q.items(5).part;
            P53 = gbd.prod.grade('P53');
            % the depth of a drawing and a load by hand
            h = gbd.prod.heat(planet, P53, struct('depth_lo', 0.5, 'depth_hi', 0.7, ...
                'p0', 1202.027, 'R', 6.944677, 'E', 113186.8));
            tc.verifyEqual([h.depth_lo, h.depth_hi, h.before_lo, h.before_hi], [0.5, 0.7, 0.62, 0.82], 'AbsTol', 1e-12);
            c = h.checks(strcmp({h.checks.id}, 'depth_load'));
            tc.verifyEqual(c.state, 'pass');
            tc.verifyEqual(c.limit, 0.2318745, 'AbsTol', 1e-6);
            tc.verifySubstring(h.source_tr, 'senin girdiğin değer');
            % a carburized shaft has no rule for its depth, a nitrided one the range of nitriding
            h = gbd.prod.heat(shaft, gbd.prod.grade('9310'));
            tc.verifyEqual(h.checks(2).state, 'not_evaluated');
            tc.verifyTrue(isnan(h.depth_lo) && isnan(h.time_h));
            h = gbd.prod.heat(shaft, gbd.prod.grade('9310'), struct('depth_lo', 0.8, 'depth_hi', 1.1));
            tc.verifyEqual({h.checks.id}, {'process', 'distortion'});
            h = gbd.prod.heat(shaft, gbd.prod.grade('N13'));
            tc.verifyEqual([h.depth_lo, h.depth_hi], [0.1, 0.3], 'AbsTol', 1e-12);
            % deep nitriding leaves a skin to grind off
            h = gbd.prod.heat(Q.items(2).part, gbd.prod.grade('N13'), struct('depth_hi', 0.7));
            tc.verifyEqual([h.stock, h.before_hi], [0.05, 0.75], 'AbsTol', 1e-12);
            tc.verifySubstring(h.checks(end).reason_en, 'porous skin');
            % the growth of a large gear: 1 to 1.5 per mille of its pitch diameter
            big = gbd.prod.manualPart('gear', struct('z', 100, 'mn', 2, 'b', 50, 'bore', 80));
            h = gbd.prod.heat(big, P53);
            tc.verifySubstring(h.checks(end).reason_tr, '0,2–0,3 mm');
            % a soft core of a ME gear, a pin hard all through
            h = gbd.prod.heat(planet, setfield(P53, 'core_HRC_lo', 28), struct('quality', 'ME')); %#ok<SFLD>
            tc.verifyEqual(h.checks(strcmp({h.checks.id}, 'core_hardness')).state, 'finding');
            h = gbd.prod.heat(Q.items(4).part, gbd.prod.grade('M50'));
            tc.verifyEqual({h.checks.id}, {'process', 'surface_hardness', 'distortion'});
            tc.verifyTrue(all(strcmp({h.checks.state}, 'pass')));
        end

        function testGrindStockByHand(tc)
            % a gear of 350 mm and module 4: it grows by 0.35 to 0.525 mm in diameter. The teeth
            % move outwards by half of it, so the middle growth adds 0.21875 sin 20° = 0.075 mm to a
            % flank, and what stays unknown is 0.04375 sin 20° = 0.015 mm
            S = gbd.prod.grindStock(350, 20, 0.75);
            tc.verifyEqual(S.growth, [0.35, 0.525], 'AbsTol', 1e-12);
            tc.verifyEqual([S.shift, S.spread, S.least], [0.0748, 0.0150, 0.1150], 'AbsTol', 1e-4);
            tc.verifyEqual([S.most, S.take], [0.18, 0.15], 'AbsTol', 1e-12);
            % a fifth of the depth before grinding: 0.47 mm allow 0.1175, 0.1175/0.5875 = 0.2
            S = gbd.prod.grindStock(74, 20, 0.47);
            tc.verifyEqual(S.growth, [0, 0]);
            tc.verifyEqual([S.least, S.most, S.take], [0.10, 0.1175, 0.11], 'AbsTol', 1e-12);
            tc.verifyEqual(S.most / (0.47 + S.most), 0.2, 'RelTol', 1e-12);
            % a deep case has no 0.18 mm; without a depth the usual stock
            tc.verifyEqual(gbd.prod.grindStock(74, 20, 2).most, 0.5);
            tc.verifyEqual(gbd.prod.grindStock(74, 20, NaN).take, 0.15);
            % the growth of an involute: the flank of a gear larger by dr lies dr sin(alpha) further out
            [r, e, rb] = deal(175, 1e-4, 175 * cosd(20));
            half = @(k) 0.1 - (tan(acos(k * rb / r)) - acos(k * rb / r));
            tc.verifyEqual((half(1 + e) - half(1)) * r * cosd(20) / (e * r), sind(20), 'RelTol', 1e-3);
        end

        function testStockOfACarburizedGear(tc)
            P53 = gbd.prod.grade('P53');
            stock = @(h) h.checks(strcmp({h.checks.id}, 'distortion'));
            % module 1.5: its window starts at 0.38 mm, a fifth of which with the stock is 0.095
            % mm. The distortion needs 0.10 mm, so the depth is raised to four times that
            small = gbd.prod.manualPart('gear', struct('z', 40, 'mn', 1.5, 'b', 20, 'bore', 20));
            h = gbd.prod.heat(small, P53);
            tc.verifyEqual([h.depth_lo, h.stock], [0.40, 0.10], 'AbsTol', 1e-12);
            tc.verifyEqual(stock(h).state, 'pass');
            tc.verifySubstring(stock(h).reason_en, 'therefore raised to 0.4 mm');
            % a stock of the user raises it as far as the tooth and the furnace allow
            h = gbd.prod.heat(small, P53, struct('stock', 0.15));
            c = stock(h);
            tc.verifyEqual({c.state, c.value}, {'finding', 0.15});
            tc.verifyEqual([h.depth_lo, h.depth_hi, c.limit], [0.50, 0.60, 0.125], 'AbsTol', 1e-12);
            tc.verifySubstring(c.reason_tr, 'Fazlalığı azalt');
            % too little for the distortion
            c = stock(gbd.prod.heat(small, P53, struct('stock', 0.05)));
            tc.verifyEqual({c.state, c.limit}, {'finding', 0.10});
            tc.verifySubstring(c.reason_en, 'at least 0.1 mm are needed');
            % a large gear with small teeth: the distortion needs more than the layer can give
            large = gbd.prod.manualPart('gear', struct('z', 480, 'mn', 1.5, 'b', 40, 'bore', 100));
            h = gbd.prod.heat(large, P53);
            c = stock(h);
            tc.verifyEqual({c.state, h.stock}, {'finding', 0.125});
            tc.verifySubstring(c.reason_en, 'needs a case depth of at least 0.54 mm');
            tc.verifySubstring(c.reason_en, 'at most 0.6 mm');
            tc.verifySubstring(c.reason_en, 'Choose a larger module');
            h = gbd.prod.heat(large, P53, struct('depth_lo', 0.54));
            tc.verifyEqual(stock(h).state, 'pass');
            tc.verifyEqual(h.stock, 0.135, 'AbsTol', 1e-12);
            % the growth takes metal from the flanks of a ring and adds it to those of a gear
            big = gbd.prod.manualPart('gear', struct('z', 100, 'mn', 3.5, 'b', 50, 'bore', 80));
            c = stock(gbd.prod.heat(big, P53));
            tc.verifySubstring(c.reason_tr, 'her yanaktan 0,075 mm daha fazla alır');
            tc.verifySubstring(c.reason_en, '±0.015 mm');
            ring = prodFixture().items(2).part;
            c = stock(gbd.prod.heat(ring, P53));
            tc.verifySubstring(c.reason_en, 'less metal to grind');
        end

        function testTheGearsOfThePt6aCanBeGround(tc)
            % its first stage has module 1.25: the least depth of the window with its stock was
            % 0.34 and 0.085 mm, and the distortion needs 0.10 mm. The furnace is now asked for
            % 0.40 + 0.10 mm. Every gear is asked for four times its stock, as far as its window goes
            res = gbd.run(gbd.accept.inputsOf('pt6a_1971'));
            tc.assertTrue(res.ok);
            asked = struct();
            for p = gbd.cad.partPlan(res).parts
                if ~strcmp(p.kind, 'gear') || strcmp(p.make_buy, 'buy')
                    continue
                end
                h = gbd.prod.heat(p, gbd.prod.grade(gbd.prod.defaultGrade(p)), struct('res', res));
                if strcmp(h.process, 'carburize')
                    c = h.checks(strcmp({h.checks.id}, 'distortion'));
                    tc.verifyEqual(c.state, 'pass', p.id);
                    asked.(p.id) = [h.depth_lo, h.depth_hi, h.stock];
                    tc.verifyGreaterThanOrEqual(h.depth_lo + 1e-9, min(4 * h.stock, h.depth_hi - 0.1), p.id);
                end
            end
            tc.verifyEqual(asked.sun1, [0.40 0.50 0.10], 'AbsTol', 1e-9);
            tc.verifyEqual(asked.planet1, [0.40 0.50 0.10], 'AbsTol', 1e-9);
        end

        function testStockOfTheCalculatorIsThatOfThePlan(tc)
            % the same gear on the heat treatment page and in the production plan
            res = designCase('M1');
            sets = gbd.calc.heat.designSets(res);
            for p = gbd.cad.partPlan(res).parts
                if ~strcmp(p.kind, 'gear')
                    continue
                end
                h = gbd.prod.heat(p, gbd.prod.grade('P53'), struct('res', res));
                v = [sets.values];
                mine = v([v.mn_mm] == p.gear.mn & endsWith({sets.label_en}, sprintf(' %d teeth', p.gear.z)));
                tc.verifyNotEmpty(mine, p.id);
                tc.verifyTrue(any(abs([mine.stock_mm] - h.stock) < 1e-9), p.id);
            end
            tc.verifyEqual(sets(end).values.stock_mm, 0, 'the nitrided ring is not ground');
        end

        function testWallOfAPin(tc)
            % 43 mm outside, 21.5 mm inside: a wall of 10.75 mm, two layers of 1.65 mm
            pin = prodFixture().items(4).part;
            M50NiL = gbd.prod.grade('M50NiL');
            h = gbd.prod.heat(pin, M50NiL);
            c = h.checks(strcmp({h.checks.id}, 'wall'));
            tc.verifyEqual({c.state, c.value, c.limit}, {'pass', 3.3, 0.56 * 10.75}, 'RelTol', 1e-12);
            thin = gbd.cad.part.pin('planet_pin', 20, 60, 12, struct('b', 40, 'qty', 3));
            h = gbd.prod.heat(thin, M50NiL);
            c = h.checks(strcmp({h.checks.id}, 'wall'));
            tc.verifyEqual(c.state, 'finding');
            tc.verifySubstring(c.reason_en, 'only 4 mm thick');
            readable(tc, h, 'thin pin');
        end

        function testUnsuitedGradeSaysSo(tc)
            planet = prodFixture().items(1).part;
            for id = {'N13', '4340', '52100', 'A357'}
                h = gbd.prod.heat(planet, gbd.prod.grade(id{1}));
                tc.verifyEqual(h.checks(1).state, 'finding', id{1});
                tc.verifySubstring(h.checks(1).reason_en, 'Choose one of these materials: Pyrowear 53');
                readable(tc, h, id{1});
            end
        end

        function testPinUnderItsRollers(tc)
            % the most loaded roller by hand: Q = 4.08 F/Z on two cylinders over the length L_w
            res = designCase('M1');
            s = gbd.arch.parts(res).planetary;
            b = s.ref.brg;
            P = gbd.cad.partPlan(res).parts;
            h = gbd.prod.heat(P(strcmp({P.id}, 'planet_pin')), gbd.prod.grade('M50NiL'), struct('res', res));
            F = hypot(b.F_gear * s.in.K_over, b.F_c * s.in.overspeed^2);
            R = 1 / (2 / b.D_w + 2 / b.d_pin);
            p0 = sqrt(4.08 * F / b.Z * 113186.8132 / (pi * R * b.L_w));
            c = h.checks(strcmp({h.checks.id}, 'depth_load'));
            tc.verifyEqual(c.limit, 2 * 0.786 * 2 * p0 * R / 113186.8132, 'RelTol', 1e-6);
            tc.verifyEqual(c.state, 'pass');
            % with a plain bearing the oil film carries it
            res = plainCase('M1');
            P = gbd.cad.partPlan(res).parts;
            pin = P(startsWith({P.id}, 'planet_pin'));
            h = gbd.prod.heat(pin(1), gbd.prod.grade('M50NiL'), struct('res', res));
            c = h.checks(strcmp({h.checks.id}, 'depth_load'));
            tc.verifyEqual(c.state, 'pass');
            tc.verifySubstring(c.reason_en, 'oil film');
        end
    end
end

function out = run(varargin)
% The output of the calculator with the defaults and the name-value pairs over them.
in = gbd.calc.defaults(gbd.calc.heat.spec());
for k = 1:2:numel(varargin)
    in.(varargin{k}) = varargin{k + 1};
end
out = gbd.calc.heat.compute(in);
end

function readable(tc, h, what)
% Every check of a part has its reason in both languages, without a raw symbol, a hole of a
% format or a number that is not one; the source names what is assumed in both.
for c = h.checks
    for t = {c.label_tr, c.label_en, c.reason_tr, c.reason_en}
        tc.verifyNotEmpty(strtrim(t{1}), [what ' ' c.id]);
        tc.verifyEmpty([notationLeaks(t{1}), regexp(t{1}, '%s|NaN|  ', 'match')], [what ' ' c.id ': ' t{1}]);
    end
end
for t = {h.source_tr, h.source_en}
    tc.verifyEmpty(notationLeaks(t{1}), what);
end
tc.verifyEqual(strcmp(gbd.prod.basis(h.source_tr), 'assumption'), ...
    contains(h.source_en, 'assumption of the app:', 'IgnoreCase', true), what);
end
