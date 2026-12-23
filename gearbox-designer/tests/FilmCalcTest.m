classdef FilmCalcTest < matlab.unittest.TestCase
    %FILMCALCTEST The oil film and the scuffing of a gear mesh (gbd.calc.film): the published
    %   example of Lynwander, the published index of the Allison AGBT gears, the scuffing loads
    %   measured from 8 to 100 m/s, the classes of risk, the planet's two flanks, the changes that
    %   lower the index, the meshes of the library's engines, and one verdict on this page and on
    %   that of the temperatures.

    methods (Test)

        function testBasics(tc)
            S = gbd.calc.film.spec();
            bad = struct('field', {'z1', 'z2', 'mn_mm', 'b_mm', 'T1_Nm', 'n1_rpm', 'K', 'Tb_C', 'Ra_um', 'Tindex_C', ...
                'da1_mm', 'lambda_min', 'z2'}, 'value', {[], 3, NaN, 0, 0, [], 0.5, 300, 5, [], 40, 50, 20}, 'set', ...
                [repmat({[]}, 1, 12), {struct('pair_type', 'internal')}]);
            verifyCalcBasics(tc, S, @gbd.calc.film.compute, bad);
            in = gbd.calc.defaults(S);
            out = gbd.calc.film.compute(in);
            tc.verifyEmpty(out.warnings);
            tc.verifyNumElements(out.figures, 4);
            % the dark bar among the changes is the design as it is, on top
            f = figure('Visible', 'off');
            tc.addTeardown(@() close(f));
            ax = axes(f);
            out.figures{2}(ax, 'tr');
            b = findobj(ax, 'Type', 'bar');
            tc.verifyEqual(find(ismember(b.CData, [0.129 0.400 0.674], 'rows')).', find(b.XData == max(b.XData)));
            tc.verifyEqual(b.YData(b.XData == max(b.XData)), out.headline.value, 'RelTol', 1e-9);
            tc.verifyTrue(issorted(b.XData), 'MATLAB gives the colours from the lowest bar up');
            % the film has no verdict without a limit, and the summary says so
            tc.verifyEqual({out.checks.id}, {'index', 'energy'});
            verifySays(tc, out.summary_tr, {'sınır girilmedi'});
            in.lambda_min = 0.5;
            tc.verifyEqual(checkOf(gbd.calc.film.compute(in), 'lambda').state, 'pass');
            verifyCalcStory(tc, 'calc.film', in, gbd.calc.film.compute(in));
        end

        function testLynwandersExample(tc)
            % Table 2 of the article: 25/85 teeth, Pd 10, 25°, 281 hp at 12,223 rpm, face 1 in, 20
            % µin rms, 160 °F, 1.22e-6 reyn, 11.4e-5 in²/lb. Columns: roll angle [°], rise with
            % f = 0.06 [°F], film [µin], film parameter
            row = [16.41, 40, 22, 0.77; 18.60, 68, 20, 0.72; 19.69, 71, 20, 0.71; 21.87, 64, 20, 0.72; 27.32, 9, 22, 0.78
                30.59, 52, 24, 0.84; 32.77, 62, 26, 0.91; 34.95, 57, 29, 1.01; 37.13, 33, 34, 1.19];
            m = pairOf(25, 85, 2.54, 25, 0, 25.4, 281 * 745.7 / (12223 * pi / 30), 12223, 20 * 0.0254 / 1.11);
            T_b = (160 - 32) / 1.8;
            c = gbd.calc.film.path(m);
            ix = gbd.calc.film.index(m, T_b, c);
            fi = gbd.calc.film.lambda(m, T_b, struct('eta', 1.22e-6 * 6894.757e3, 'alpha', 11.4e-5 / 6894.757 * 1e9), c);
            roll = rad2deg(2 * c.r1 / c.G.db1);
            at = @(y) interp1(roll, y, row(:, 1));
            tc.verifyEqual(1.8 * at(ix.path), row(:, 2), 'AbsTol', 1.2);
            tc.verifyEqual(at(fi.path) / 0.0254, row(:, 3), 'AbsTol', 0.6);
            tc.verifyEqual(at(fi.path) / fi.sigma, row(:, 4), 'AbsTol', 0.011);
            % 'the index of 231 °F presents a low scoring risk'
            tc.verifyEqual(1.8 * ix.T + 32, 231, 'AbsTol', 0.7);
            tc.verifyEqual(roll(ix.k), 19.69, 'AbsTol', 0.3);
            tc.verifyEqual(ix.mu, 0.1, 'RelTol', 1e-4);
        end

        function testAllisonsGears(tc)
            % NASA CR-179625, Tables 5.1-I and 5.1-II: 36/48/132 teeth, Pd 7, 22.5°, 26°, 12,520
            % ft/min, 3,239 lb on an inch of face, oil at 180 °F; indices 287 and 202 °F. The finish
            % is called ultrasmooth without a number: 0.1 µm here
            b = 100;
            for z = {[36 48], 287, false; [48 132], 202, true}.'
                [teeth, want, internal] = z{:};
                d1 = teeth(1) * 25.4 / 7 / cosd(26);
                m = pairOf(teeth(1), teeth(2), 25.4 / 7, 22.5, 26, b, 3239 * 0.1751268 * b * d1 / 2000, ...
                    12520 * 0.00508 * 60000 / (pi * d1), 0.1);
                m.internal = internal;
                tc.verifyEqual(1.8 * gbd.calc.film.index(m, (180 - 32) / 1.8).T + 32, want, 'AbsTol', 2);
            end
        end

        function testMeasuredScuffing(tc)
            % the loads at which the test gears scuffed: no energy lies below the limit of its speed, and
            % at the lowest points it touches them
            T = gbd.calc.film.scuffed();
            tc.verifyEqual(height(T), 16);
            oil = struct('eta', 9.3, 'T_scuff', (146 + 59 * log(68) - 32) / 1.8);
            limit = zeros(height(T), 1);
            for k = 1:height(T)
                m = pairOf(25, 85, 2.54, 25, 0, 25.4, 160, 12223, 0.4);
                m.n1 = 12223 * T.v_ms(k) / gbd.calc.film.path(m).v;
                limit(k) = gbd.calc.film.energy(m, 90, oil).limit;
            end
            tc.verifyTrue(all(T.E >= limit), mat2str([T.v_ms, T.E, limit], 3));
            for v = {T.v_ms < 10, T.v_ms == 20, T.v_ms > 30}
                tc.verifyLessThan(min(T.E(v{1}) ./ limit(v{1})), 1.05);
            end
            % hotter teeth and another oil: the room up to its scuffing temperature
            m.n1 = 12223;
            e = gbd.calc.film.energy(m, 110, 'mil23699');
            tc.verifyEqual(e.limit, 2 * (218.3 - 110) / (oil.T_scuff - 90), 'RelTol', 1e-3);
            tc.verifyLessThan(gbd.calc.film.energy(m, 110, 'mil7808').limit, e.limit);
            m.n1 = 12223 * 101 / 40.6;
            tc.verifyTrue(isnan(gbd.calc.film.energy(m, 110, 'mil23699').limit));
            % the friction the energy rests on, against the measured losses of the first pair (Fig. 3):
            % 5.4 kW at 1,780 N·m and 100 m/s, 1.5 kW at 20 m/s
            want = [100, 5.4, 0.0250; 20, 1.5, 0.0348];
            t = T(1, :);
            for k = 1:2
                m = pairOf(t.z1, t.z2, t.mn_mm, 20, 5, 20, 1780 / 1.5, 1000, 0.3);
                [m.x1, m.x2, m.da1, m.da2, m.relief] = deal(t.x1, t.x2, t.da1_mm, t.da2_mm, false);
                c = gbd.calc.film.path(m);
                m.n1 = 1000 * want(k, 1) / c.v;
                mu = gbd.calc.film.energy(m, 90, oil).mu;
                tc.verifyEqual(mu, want(k, 3), 'RelTol', 0.2);
            end
            % the index at those loads: above 136 °C in every test, so none scuffed at a low risk
            for k = 1:height(T)
                t = T(k, :);
                m = pairOf(t.z1, t.z2, t.mn_mm, 20, 5, 20, t.T2_Nm / 1.5, 1000, 0.3);
                [m.x1, m.x2, m.da1, m.da2, m.relief] = deal(t.x1, t.x2, t.da1_mm, t.da2_mm, false);
                m.n1 = 1000 * t.v_ms / gbd.calc.film.path(m).v;
                tc.verifyGreaterThan(gbd.calc.film.index(m, 90).T, 136);
            end
        end

        function testRiskBands(tc)
            [low, high] = deal((276 - 32) / 1.8, (338 - 32) / 1.8);
            m = pairOf(25, 85, 2.54, 25, 0, 25.4, 163.7, 12223, 0.4);
            dT = gbd.calc.film.index(m, 0).dT;
            tc.verifyEqual(gbd.calc.film.index(m, low - dT).risk, 0.05, 'AbsTol', 1e-9);
            tc.verifyEqual(gbd.calc.film.index(m, high - dT).risk, 0.30, 'AbsTol', 1e-9);
            of = @(T, E, v) gbd.calc.film.judge(struct('ok', true, 'T', T), struct('ok', true, 'E', E, 'limit', ...
                2 + 0 / (v <= 100)), v, 170);       % no limit above 100 m/s
            tc.verifyEqual(of(135, 1, 50).class, 'low');
            tc.verifyEqual(of(137, 1, 50).class, 'medium');
            tc.verifyEqual(of(171, 1, 50).class, 'high');
            tc.verifyEqual(of(150, 1, 50).state, 'pass');
            tc.verifyEqual(of(180, 1, 50).state, 'high');       % the energy excuses only a fast mesh
            tc.verifyEqual(of(180, 1, 80).state, 'unsure');
            tc.verifyEqual(of(180, 3, 80).state, 'high');
            tc.verifyEqual(of(150, 3, 50).state, 'unsure');
            tc.verifyEqual({of(150, 1, 120).energy, of(150, 1, 120).state}, {'not_evaluated', 'not_evaluated'});
            tc.verifyEqual(of(180, 1, 120).state, 'unsure');
            % a medium risk passes and says so
            in = gbd.calc.defaults(gbd.calc.film.spec());
            in.Tb_C = 110;
            out = gbd.calc.film.compute(in);
            tc.verifyEqual(out.headline.state, 'pass');
            tc.verifyEqual({out.warnings.code, out.warnings.severity}, {'film_medium', 'info'});
        end

        function testByHand(tc)
            % the end of the path without relief, a spur pair 20/40, module 4, 20°, width 40,
            % 500 N·m at 6,000 rpm, Ra 0.4: load share 1/3 at the tip of gear 1
            m = pairOf(20, 40, 4, 20, 0, 40, 500, 6000, 0.4);
            m.relief = false;
            c = gbd.calc.film.path(m);
            N = 120 * sind(20);
            r1 = sqrt(88^2 - (80 * cosd(20))^2) / 2;
            tc.verifyEqual([c.r1(end), c.r2(end)], [r1, N - r1], 'RelTol', 1e-12);
            tc.verifyEqual([c.X(1), c.X(end), max(c.X)], [1 / 3, 1 / 3, 1], 'RelTol', 1e-12);
            tc.verifyEqual(c.Ft, 12500, 'RelTol', 1e-12);
            S = 1.11 * 0.4 / 0.0254;
            r2 = N - r1;
            in = 1 / 25.4;                          % the relation as it is printed: lb, in, °F
            W = 12500 / 3 / 40 / 0.1751268;
            Z = 0.0175 * abs(sqrt(r1 * in) - sqrt(r2 * in / 2)) / (cosd(20)^0.75 * (r1 * r2 * in / (r1 + r2))^0.25);
            tc.verifyEqual(1.8 * gbd.calc.film.index(m, 100, c).path(end), W^0.75 * 50 / (50 - S) * Z * sqrt(6000), 'RelTol', 1e-5);
            % the friction energy there: gear 2 rolls more slowly and takes up more
            e = gbd.calc.film.energy(m, 100, struct('eta', 5, 'T_scuff', 218), c);
            w = 12500 / 3 / 40 / cosd(20);
            [v1, v2] = deal(r1 * 0.2 * pi, r2 * 0.1 * pi);
            share = sqrt([v1 v2]) / (sqrt(v1) + sqrt(v2));
            tc.verifyEqual(e.path(end), max(share .* e.mu * w * abs(v1 - v2) ./ [v1 v2]), 'RelTol', 1e-9);
        end

        function testHelicalTeethWithoutRelief(tc)
            % wide helical teeth without relief carry the load evenly: least contact length of
            % 31/112, module 2, 15°, width 52 (ε_α 1.6741, ε_β 2.142), and a far higher index
            m = pairOf(31, 112, 2, 20, 15, 52, 388.5, 22000, 0.3);
            with = gbd.calc.film.index(m, 110);
            m.relief = false;
            c = gbd.calc.film.path(m);
            beta_b = asin(sind(15) * cosd(20));
            tc.verifyEqual(c.be, 52 * (1.6741 - 0.6741 * 0.142 / 2.142) / cos(beta_b), 'RelTol', 1e-3);
            tc.verifyEqual(c.X, ones(size(c.X)));
            % the load on the slanted line, normal to the flank
            tc.verifyEqual(c.wn(1), c.Ft / cos(c.G.alpha_wt) / 52 / (1.6741 - 0.6741 * 0.142 / 2.142), 'RelTol', 1e-3);
            % no step in the load where the overlap ratio reaches 1
            m.b = 1.0001 * pi * 2 / sind(15);
            a = gbd.calc.film.path(m);
            m.b = 0.9999 * m.b / 1.0001;
            tc.verifyEqual(gbd.calc.film.path(m).w(1), a.w(1), 'RelTol', 1e-2);
            m.b = 52;
            tc.verifyGreaterThan(gbd.calc.film.index(m, 110).dT, 2 * with.dT);
        end

        function testChangesAreTrue(tc)
            % each change gives the index it promises when it is entered
            in = gbd.calc.defaults(gbd.calc.film.spec());
            [in.tip_relief, in.Tindex_C, in.T1_Nm] = deal('no', 120, 260);
            out = gbd.calc.film.compute(in);
            tc.verifyEqual(checkOf(out, 'index').state, 'finding');
            ch = gbd.calc.film.changes(gbd.calc.film.meshOf(in), in.Tb_C, in.Tindex_C);
            tc.verifyEqual({ch(1:5).id}, {'relief', 'finish', 'module', 'width', 'oil'});
            set = {'tip_relief', 'yes'; 'Ra_um', 0.2; 'mn_mm', 2.5; 'b_mm', 27.94; 'Tb_C', in.Tb_C - 10};
            for k = 1:5
                q = in;
                q.(set{k, 1}) = set{k, 2};
                if k == 3
                    [q.z1, q.z2] = deal(25, 86);
                end
                tc.verifyEqual(ch(k).T, checkOf(gbd.calc.film.compute(q), 'index').value, 'RelTol', 1e-12, ch(k).id);
            end
            tc.verifyEqual(rowValue(out, 'if_relief'), ch(1).T);
        end

        function testPlanetFlanks(tc)
            % the sun drives the planet and the planet pushes the ring; both meshes of a stage carry
            % the same load, the ring's stays cooler; K holds the sharing between the planets
            sets = gbd.calc.film.designSets(designCase('M1'));
            tc.verifyNumElements(sets, 3);
            v = [sets.values];
            tc.verifyEqual({v.pair_type}, {'external', 'external', 'internal'});
            tc.verifyEqual([v.K], [1 1.19 1.19]);
            tc.verifyEqual({v.film_driver}, {'gear1', 'gear2', 'gear1'});     % 31 planet teeth, 39 on the sun
            tc.verifyEqual(v(3).da2_mm, 223.29, 'AbsTol', 0.01);              % the shortened teeth of the ring
            T = arrayfun(@(s) checkOf(runSet(s), 'index').value, sets);
            tc.verifyGreaterThan(T(1), T(2));
            tc.verifyGreaterThan(T(2), T(3));
            for s = sets
                out = runSet(s);
                gbd.calc.validateOut(out, gbd.calc.film.spec());
            end
        end

        function testLibraryEngines(tc)
            % with tip relief every mesh of the library's engines stays below the limit, the first
            % stages at a medium risk; without it the first stage of the T700 scuffs by both calculations
            for id = {'study_t700', 'ct7_9', 't56_a1', 'pt6a_1971'}
                sets = gbd.calc.film.designSets(gbd.run(gbd.accept.inputsOf(id{1})));
                for s = sets
                    out = runSet(s);
                    fprintf('@ %s | %s | v %.1f | Tb %.1f | index %.1f | E %.2f | h %.3f | lambda %.2f | relief %.1f\n', id{1}, ...
                        s.label_en, rowValue(out, 'v'), s.values.Tb_C, rowValue(out, 'index'), rowValue(out, 'energy'), ...
                        rowValue(out, 'h'), rowValue(out, 'lambda'), rowValue(out, 'relief'));
                    tc.verifyEqual(out.headline.state, 'pass', [id{1} ' ' s.label_en]);
                end
                if strcmp(id{1}, 'study_t700')
                    s = sets(1);
                    s.values.tip_relief = 'no';
                    out = runSet(s);
                    tc.verifyEqual({out.checks.state}, {'finding', 'finding'});
                    tc.verifyEqual({out.warnings.field}, {'tip_relief', 'tip_relief'});
                end
            end
        end

        function testSameVerdictOnBothPages(tc)
            % the page of the temperatures and this one give the same verdict. Their index may differ a
            % little: there the outlet temperature is that of the network, whose housing gives heat away
            for arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
                res = designCase(arch{1});
                sets = gbd.calc.film.designSets(res);
                s = gbd.calc.thermal.designSets(res);
                in = gbd.calc.defaults(gbd.calc.thermal.spec());
                for f = fieldnames(s.values).'
                    in.(f{1}) = s.values.(f{1});
                end
                out = gbd.calc.thermal.compute(in);
                worst = 'pass';
                for k = 1:numel(sets)
                    one = runSet(sets(k));
                    tc.verifyEqual(rowValue(out, sprintf('index%d', k)), rowValue(one, 'index'), 'AbsTol', 3, ...
                        [arch{1} ' ' sets(k).label_en]);
                    if ~strcmp(one.headline.state, 'pass')
                        worst = one.headline.state;
                    end
                end
                tc.verifyEqual(checkOf(out, 'scuffing').state, worst, arch{1});
            end
        end

        function testFast(tc)
            m = pairOf(31, 112, 2, 20, 15, 52, 388.5, 22000, 0.3);
            f = @() [gbd.calc.film.index(m, 110).T, gbd.calc.film.lambda(m, 110, 'mil23699').lam];
            f();
            t = tic;
            for k = 1:50
                f();
            end
            tc.verifyLessThan(toc(t) / 50, 0.01);
        end
    end
end

function m = pairOf(z1, z2, mn, alpha, beta, b, T1, n1, Ra)
% An external pair with standard teeth and tip relief, gear 1 driving.
m = struct('z1', z1, 'z2', z2, 'mn', mn, 'alpha_n', alpha, 'beta', beta, 'b', b, 'x1', 0, 'x2', 0, 'internal', false, ...
    'da1', [], 'da2', [], 'T1', T1, 'n1', n1, 'K', 1, 'Ra', Ra, 'relief', true, 'driver', 1);
end

function out = runSet(s)
% The result of a design set, the other inputs at their defaults but the flanks of the app's
% own assumption, ground to Ra 0.3.
in = gbd.calc.defaults(gbd.calc.film.spec());
for f = fieldnames(s.values).'
    in.(f{1}) = s.values.(f{1});
end
out = gbd.calc.film.compute(in);
end
