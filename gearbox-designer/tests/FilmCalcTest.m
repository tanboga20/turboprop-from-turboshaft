classdef FilmCalcTest < matlab.unittest.TestCase
    %FILMCALCTEST The oil film and the scuffing of a gear mesh (gbd.calc.film): the published
    %   example of Lynwander, the published index of the Allison AGBT gears, the scuffing loads
    %   measured from 8 to 100 m/s, the gears whose fate is known, the three verdicts, the planet's
    %   two flanks, the changes that cool the contact, the meshes of the library's engines, and one
    %   verdict on this page and on that of the temperatures.

    methods (Test)

        function testBasics(tc)
            S = gbd.calc.film.spec();
            bad = struct('field', {'z1', 'z2', 'mn_mm', 'b_mm', 'T1_Nm', 'n1_rpm', 'K', 'Tb_C', 'Ra_um', 'Tscuff_C', ...
                'da1_mm', 'lambda_min', 'z2'}, 'value', {[], 3, NaN, 0, 0, [], 0.5, 300, 5, 40, 40, 50, 20}, 'set', ...
                [repmat({[]}, 1, 12), {struct('pair_type', 'internal')}]);
            verifyCalcBasics(tc, S, @gbd.calc.film.compute, bad);
            in = gbd.calc.defaults(S);
            out = gbd.calc.film.compute(in);
            tc.verifyEmpty(out.warnings);
            tc.verifyNumElements(out.figures, 6);
            % the dark bar among the changes is the design as it is, on top
            f = figure('Visible', 'off');
            tc.addTeardown(@() close(f));
            ax = axes(f);
            out.figures{2}(ax, 'tr');
            b = findall(ax, 'Type', 'bar');
            tc.verifyEqual(find(ismember(b.CData, [0.129 0.400 0.674], 'rows')).', find(b.XData == max(b.XData)));
            tc.verifyEqual(b.YData(b.XData == max(b.XData)), out.headline.value, 'RelTol', 1e-9);
            tc.verifyTrue(issorted(b.XData), 'MATLAB gives the colours from the lowest bar up');
            % the film has no verdict without a limit, and the summary says so
            tc.verifyEqual({out.checks.id}, {'contact', 'flank_fracture', 'micropitting'});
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
            % 16 loads at which test gears scuffed, mineral oil at 90 °C. The least temperature between
            % the teeth stays nearly the same from 20 to 80 m/s: its scatter is no more than the 15 % of
            % the method. The index lies below its limit of 170 °C at many of these loads
            T = gbd.calc.film.scuffed();
            tc.verifyEqual(height(T), 16);
            T.index = zeros(height(T), 1);
            for k = 1:height(T)
                t = T(k, :);
                m = pairOf(t.z1, t.z2, t.mn_mm, 20, 5, 20, t.T2_Nm / 1.5, 1000, 0.3);
                [m.x1, m.x2, m.da1, m.da2, m.relief] = deal(t.x1, t.x2, t.da1_mm, t.da2_mm, false);
                m.n1 = 1000 * t.v_ms / gbd.calc.film.path(m).v;
                T.index(k) = gbd.calc.film.index(m, 90).T;
                fprintf('@ scuffed %3.0f m/s contact %.1f index %.1f\n', t.v_ms, t.contact, T.index(k));
            end
            x = T.contact(T.v_ms >= 20 & T.v_ms <= 80);
            tc.verifyLessThan(std(x) / mean(x), 0.15);
            tc.verifyGreaterThan(min(T.contact), 120);
            tc.verifyGreaterThan(nnz(T.index < 170), 5);
            % the friction against the measured losses of the first pair (Fig. 3): 5.4 kW at
            % 1,780 N·m and 100 m/s, 1.5 kW at 20 m/s. The formula lies above it, on the safe side,
            % by half at 20 m/s and by two thirds at 100 m/s
            want = [100, 5.4, 0.0250; 20, 1.5, 0.0348];
            t = T(1, :);
            for k = 1:2
                m = pairOf(t.z1, t.z2, t.mn_mm, 20, 5, 20, 1780 / 1.5, 1000, 0.3);
                [m.x1, m.x2, m.da1, m.da2, m.relief] = deal(t.x1, t.x2, t.da1_mm, t.da2_mm, false);
                m.n1 = 1000 * want(k, 1) / gbd.calc.film.path(m).v;
                mu = gbd.therm.flash(m, m.T1, m.n1, m.Ra, 9.3, 1).mu;
                fprintf('@ friction %.0f m/s %.4f measured %.4f\n', want(k, 1), mu, want(k, 3));
                tc.verifyGreaterThan(mu, want(k, 3));
                tc.verifyLessThan(mu, 1.75 * want(k, 3));
            end
        end

        function testProvenGears(tc)
            % the check is right about every gear whose fate is known: those that scuffed come out above
            % the mean scuffing temperature of their oil, the sound ones below. The older index calls
            % most of the sound gears dangerous, which is why it only stands beside
            T = gbd.therm.provenGears();
            tc.verifyGreaterThanOrEqual(nnz(T.scuffed), 1);
            tc.verifyGreaterThanOrEqual(nnz(~T.scuffed), 7);
            tc.verifyEqual(T.contact > T.limit, T.scuffed, strjoin(compose('%s %.0f', T.id, T.contact), ', '));
            tc.verifyGreaterThan(nnz(T.index(~T.scuffed) > 170), 3);
            tc.verifyTrue(all(startsWith(T.source_url, "https://")));
        end

        function testThreeVerdicts(tc)
            % passed: the best estimate below the mean and the worst below the temperature at which one
            % gear in ten scuffs. Not certain: only the worst one is above. Not passed: the best is
            of = @(mid, worst) gbd.therm.scuff(50, [mid worst] - 50, 200);
            low = 200 * (1 - 1.28155 * 0.15);
            tc.verifyEqual(of(150, 160).low, low, 'RelTol', 1e-5);
            tc.verifyEqual(of(low, 200).risk, [0.1 0.5], 'AbsTol', 1e-5);
            tc.verifyEqual({of(150, 160).state, of(150, 170).state, of(199, 230).state, of(201, 201).state, of(NaN, 100).state}, ...
                {'pass', 'unsure', 'unsure', 'finding', 'not_evaluated'});
            tc.verifyEqual([of(150, 170).value, of(150, 170).limit, of(210, 230).value, of(210, 230).limit], [170 low 210 200], 'RelTol', 1e-5);
            % the page says each of them in its own words
            in = gbd.calc.defaults(gbd.calc.film.spec());
            out = gbd.calc.film.compute(in);
            tc.verifyEqual(out.headline.state, 'pass');
            T = out.headline.value;
            in.Tscuff_C = T + 5;
            unsure = gbd.calc.film.compute(in);
            in.Tscuff_C = T - 5;
            bad = gbd.calc.film.compute(in);
            tc.verifyEqual({unsure.headline.state, bad.headline.state}, {'finding', 'finding'});
            tc.verifyEqual([unsure.warnings.code, "" + bad.warnings.code], ["film_scuffing", "film_scuffing"]);
            tc.verifyNotEqual(unsure.checks(1).reason_tr, bad.checks(1).reason_tr);
            verifySays(tc, unsure.checks(1).reason_tr, {'kesin değil'});
            % the bands of the index
            [low, high] = deal((276 - 32) / 1.8, (338 - 32) / 1.8);
            m = pairOf(25, 85, 2.54, 25, 0, 25.4, 163.7, 12223, 0.4);
            dT = gbd.calc.film.index(m, 0).dT;
            tc.verifyEqual(gbd.calc.film.index(m, low - dT).risk, 0.05, 'AbsTol', 1e-9);
            tc.verifyEqual(gbd.calc.film.index(m, high - dT).risk, 0.30, 'AbsTol', 1e-9);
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
            % the load normal to the flank there
            tc.verifyEqual(c.wn(end), 12500 / 3 / 40 / cosd(20), 'RelTol', 1e-12);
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
            b = gbd.calc.film.path(m);
            tc.verifyEqual([b.w(1), b.wn(1)], [a.w(1), a.wn(1)], 'RelTol', 1e-2);
            m.b = 52;
            tc.verifyGreaterThan(gbd.calc.film.index(m, 110).dT, 2 * with.dT);
            % narrow teeth: at times one line alone goes from side to side and carries everything
            m.b = 0.3 * pi * 2 / sind(15);
            c = gbd.calc.film.path(m);
            tc.verifyEqual([c.G.eps_beta, max(c.wn)], [0.3, c.Ft / cos(c.G.alpha_wt) / m.b], 'RelTol', 1e-9);
        end

        function testChangesAreTrue(tc)
            % each change gives the temperature it promises when it is entered. The finer module
            % brings nothing here: its pinion has whole teeth, is 1 mm smaller and carries more force
            in = gbd.calc.defaults(gbd.calc.film.spec());
            [in.tip_relief, in.Tscuff_C, in.T1_Nm] = deal('no', 130, 260);
            out = gbd.calc.film.compute(in);
            tc.verifyEqual(checkOf(out, 'contact').state, 'finding');
            ch = gbd.calc.film.changes(gbd.calc.film.meshOf(in), in.film_oil, in.Tb_C, in.Tteeth_C, in.Tscuff_C);
            tc.verifyEqual({ch(1:5).id}, {'relief', 'finish', 'module', 'width', 'oil'});
            set = {'tip_relief', 'yes'; 'Ra_um', 0.2; 'mn_mm', 2.5; 'b_mm', 27.94; 'Tb_C', in.Tb_C - 10};
            for k = 1:5
                q = in;
                q.(set{k, 1}) = set{k, 2};
                if k == 3
                    [q.z1, q.z2] = deal(25, 86);
                elseif k == 5
                    q.Tteeth_C = in.Tteeth_C - 10;
                end
                tc.verifyEqual(ch(k).T, rowValue(gbd.calc.film.compute(q), 'contact'), 'RelTol', 1e-12, ch(k).id);
                if k ~= 3
                    tc.verifyLessThan(ch(k).T, rowValue(out, 'contact'), ch(k).id);
                end
            end
            tc.verifyEqual(rowValue(out, 'if_relief'), ch(1).T);
            % a gearbox oil is offered only where nothing else is enough
            [in.Tscuff_C, in.Tteeth_C] = deal([], 190);
            ch = gbd.calc.film.changes(gbd.calc.film.meshOf(in), in.film_oil, in.Tb_C, in.Tteeth_C, 218.3);
            tc.verifyTrue(ismember('ep', {ch.id}));
            in.Tteeth_C = 95;
            in.tip_relief = 'yes';
            ch = gbd.calc.film.changes(gbd.calc.film.meshOf(in), in.film_oil, in.Tb_C, in.Tteeth_C, 218.3);
            tc.verifyFalse(ismember('ep', {ch.id}));
        end

        function testPlanetFlanks(tc)
            % the sun drives the planet and the planet pushes the ring; both meshes of a stage carry
            % the same load, the ring's stays cooler; K holds the sharing between the planets
            res = designCase('M1');
            t = res.R.best.t;
            K = res.R.in.Kgam(res.R.in.N_list == t.N);
            sets = gbd.calc.film.designSets(res);
            tc.verifyNumElements(sets, 3);
            of = @(name) arrayfun(@(s) s.values.(name), sets, 'UniformOutput', false);
            tc.verifyEqual(of('pair_type'), {'external', 'external', 'internal'});
            tc.verifyEqual(cell2mat(of('K')), [1 K K]);
            sun = sprintf('gear%d', 1 + (t.zp < t.zs));                         % the wheel with fewer teeth is gear 1
            tc.verifyEqual(of('film_driver'), {'gear1', sun, 'gear1'});
            da = gbd.calc.planetary.ringTip(t.zp, t.zr, res.R.best.s2.m, 20);   % the shortened teeth of the ring
            tc.verifyEqual(sets(3).values.da2_mm, da, 'AbsTol', 0.01);
            tc.verifyEqual(arrayfun(@(s) isfield(s.values, 'CHD_mm'), sets), [true true false]);   % carburized layer
            T = arrayfun(@(s) rowValue(runSet(s), 'contact'), sets);
            tc.verifyGreaterThan(T(1), T(2));
            tc.verifyGreaterThan(T(2), T(3));
            for s = sets
                out = runSet(s);
                gbd.calc.validateOut(out, gbd.calc.film.spec());
            end
        end

        function testLibraryEngines(tc)
            % the meshes of the library's engines: none is hotter between the teeth than the mean
            % scuffing temperature of the oil, and the flanks pass the two checks of the ISO
            % documents; without tip relief the first stage of the T700 is more than 20 K hotter,
            % and the way out is a cooler tooth.
            % The small teeth of the PT6A's first stage curve more than the fracture calculation covers
            % (radius below 5 mm): that check stays open and the page says why
            for id = {'study_t700', 'ct7_9', 't56_a1', 'pt6a_1971'}
                sets = gbd.calc.film.designSets(gbd.run(gbd.accept.inputsOf(id{1})));
                for s = sets
                    out = runSet(s);
                    fprintf('@ %s | %s | v %.1f | teeth %.1f %.1f | contact %.1f %.1f | index %.1f | h %.3f | lambda %.2f | relief %.1f | %s\n', ...
                        id{1}, s.label_en, rowValue(out, 'v'), s.values.Tteeth_C, s.values.Tteeth_max_C, rowValue(out, 'contact'), ...
                        s.values.Tteeth_max_C + rowValue(out, 'flash'), rowValue(out, 'index'), rowValue(out, 'h'), ...
                        rowValue(out, 'lambda'), rowValue(out, 'relief'), out.headline.state);
                    tc.verifyLessThan(rowValue(out, 'contact'), rowValue(out, 'scuff'), [id{1} ' ' s.label_en]);
                    if strcmp(s.values.pair_type, 'internal')
                        continue
                    end
                    tc.verifyEqual(checkOf(out, 'micropitting').state, 'pass', [id{1} ' ' s.label_en]);
                    c = checkOf(out, 'flank_fracture');
                    if strcmp(id{1}, 'pt6a_1971') && s.values.mn_mm < 1.5
                        tc.verifyEqual(c.state, 'not_evaluated');
                        tc.verifySubstring(c.reason_en, 'radius of curvature');
                        tc.verifySubstring(out.summary_en, c.reason_en);
                    else
                        tc.verifyEqual(c.state, 'pass', [id{1} ' ' s.label_en]);
                    end
                end
                if strcmp(id{1}, 'study_t700')
                    s = sets(1);
                    s.values.tip_relief = 'no';
                    out = runSet(s);
                    tc.verifyGreaterThan(rowValue(out, 'contact'), rowValue(runSet(sets(1)), 'contact') + 20);
                    tc.verifyEqual(out.warnings(1).field, 'Tteeth_max_C');
                end
            end
        end

        function testSameVerdictOnBothPages(tc)
            % the page of the temperatures and this one give the same temperature and the same verdict
            for arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
                res = designCase(arch{1});
                sets = gbd.calc.film.designSets(res);
                s = gbd.calc.thermal.designSets(res);
                in = gbd.calc.defaults(gbd.calc.thermal.spec());
                for f = fieldnames(s(1).values).'
                    in.(f{1}) = s(1).values.(f{1});
                end
                out = gbd.calc.thermal.compute(in);
                worst = 'pass';
                for k = 1:numel(sets)
                    one = runSet(sets(k));
                    tc.verifyEqual(rowValue(out, sprintf('contact%d', k)), rowValue(one, 'contact'), 'AbsTol', 0.5, ...
                        [arch{1} ' ' sets(k).label_en]);
                    if ~strcmp(checkOf(one, 'contact').state, 'pass')
                        worst = checkOf(one, 'contact').state;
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
