classdef LubeCalcTest < matlab.unittest.TestCase
    %LUBECALCTEST The lubrication system (gbd.calc.lube): jets, pump, tank and cooler
    %   against the values of a separate Python calculation, the
    %   pipe friction, each unit conversion by hand, the system of a design and of the page.

    methods (Test)

        function testBasics(tc)
            S = gbd.calc.lube.spec();
            half = S.inputs(strcmp({S.inputs.id}, 'lube_heat')).default;
            half.count(1) = 1.5;
            kind = half;
            kind.count(1) = 1;
            kind.kind(2) = 6;
            bad = struct('field', {'Tin_C', 'dT_K', 'ds_mm', 'mair_kgs', 'lube_heat', 'lube_heat', 'dmin_mm'}, ...
                'value', {[], 0, NaN, -1, half, kind, 2.5});
            verifyCalcBasics(tc, S, @gbd.calc.lube.compute, bad);
        end

        function testMeshJets(tc)
            J = gbd.calc.lube.jets(3120, 1, 'mesh', earlier());
            tc.verifyEqual([J.flow, J.d], [3.343137728, 1.556625545], 'RelTol', 1e-6);
            tc.verifyEqual(J.jets, 2);
            J = gbd.calc.lube.jets(3150, 4, 'mesh', earlier());
            tc.verifyEqual([J.flow, J.d], [3.753440055, 0.7820457087], 'RelTol', 1e-6);
            tc.verifyEqual(J.jets, 8);
            % the small into-mesh jets are at the smallest diameter, so more flows than needed
            tc.verifyEqual(J.d_side(1), 0.6);
            tc.verifyGreaterThan(J.flow, J.need);
            % one jet for each accessory mesh
            J = gbd.calc.lube.jets(165.3, 3, 'mesh1', earlier());
            tc.verifyEqual([J.flow, J.d, J.jets], [1.043056318, 0.6, 3], 'RelTol', 1e-6);
        end

        function testBearingJets(tc)
            J = gbd.calc.lube.jets(540, 4, 'bearing', earlier());
            tc.verifyEqual([J.flow, J.d], [1.390741757, 0.6], 'RelTol', 1e-6);
            J = gbd.calc.lube.jets(1900, 3, 'bearing', earlier());
            tc.verifyEqual([J.flow, J.d], [2.035885155, 0.8382508629], 'RelTol', 1e-6);
            p = earlier();
            p.Q_min = 0;
            J = gbd.calc.lube.jets(0, 2, 'spline', p);
            tc.verifyEqual([J.flow, J.need], [0.6953708787, 0.3], 'RelTol', 1e-6);
            % a smallest flow above that of the heat governs
            p.Q_min = 1.5;
            J = gbd.calc.lube.jets(540, 4, 'bearing', p);
            tc.verifyEqual(J.need, 6, 'RelTol', 1e-12);
            tc.verifyEqual(J.flow, 6, 'RelTol', 1e-9);
        end

        function testJetByHand(tc)
            % 3 kW / (900 kg/m³ 2000 J/(kg K) 20 K) = 8.3333e-5 m³/s = 5 L/min. One jet of
            % 100 kPa: v = sqrt(2e5/900) = 14.907 m/s, Cd 0.7: 10.435 m/s,
            % A = 7.986 mm², d = 3.1888 mm; above 2 mm it becomes three of 1.8411 mm
            p = struct('rho', 900, 'cp', 2000, 'dT', 20, 'dp_jet', 100, 'Cd', 0.7, 'd_min', 0.5, ...
                'd_max', 5, 'into_mesh', 0.3, 'Q_min', 0, 'Q_spline', 0);
            J = gbd.calc.lube.jets(3000, 1, 'mesh1', p);
            tc.verifyEqual([J.need, J.flow, J.v, J.d], [5, 5, 10.435, 3.1888], 'RelTol', 1e-4);
            p.d_max = 2;
            J = gbd.calc.lube.jets(3000, 1, 'mesh1', p);
            tc.verifyEqual([J.flow, J.jets, J.d], [5, 3, 1.8411], 'RelTol', 1e-4);
            % all the oil on one side of the mesh: no jet on the other
            p.into_mesh = 0;
            tc.verifyEqual(gbd.calc.lube.jets(3000, 1, 'mesh', p).jets, 3);
        end

        function testDischargeCoefficientOfTheSource(tc)
            % NASA TM-87096: at 1480 psi an orifice of 0.04 in passes about 1.3 gal/min and
            % one of 0.02 in 0.33 gal/min; with 950 kg/m³ that is Cd = 0.7
            p = earlier();
            [p.rho, p.dp_jet, p.d_max] = deal(950, 1480 * 6.894757, 5);
            for k = 1:2
                p.d_min = 1.016 / k;
                J = gbd.calc.lube.jets(0, 1, 'mesh1', p);
                tc.verifyEqual(J.flow / 3.785412, 1.3 / k^2, 'RelTol', 0.03);
            end
        end

        function testPipe(tc)
            tc.verifyEqual(ofRe(1e5, 1e-4).f, 0.0185139, 'AbsTol', 1e-6);
            tc.verifyEqual(ofRe(1e5, 1e-4).regime, 'turbulent');
            tc.verifyEqual(ofRe(1000, 1e-4).f, 0.064, 'RelTol', 1e-9);
            tc.verifyEqual(ofRe(1000, 1e-4).regime, 'laminar');
            r = ofRe(3000, 1e-4);
            tc.verifyEqual(r.regime, 'transition');
            tc.verifyGreaterThan(r.f, 64 / 3000);
            % by hand: 6 L/min = 1e-4 m³/s in 10 mm: v = 1.27324 m/s; 10 mm²/s: Re 1273.24,
            % f = 0.0502655; 2 m, 900 kg/m³: f L/d rho v²/2 = 7333.9 Pa
            r = gbd.calc.lube.pipe(6, 10, 2, 0, 10, 900);
            tc.verifyEqual([r.v, r.Re, r.f, r.dp], [1.27324, 1273.24, 0.0502655, 7.3339], 'RelTol', 1e-4);
            r = gbd.calc.lube.pipe(0, 10, 2, 0, 10, 900);
            tc.verifyEqual([r.v, r.dp], [0, 0]);
        end

        function testPump(tc)
            % by hand: 30 L/min = 5e-4 m³/s at 500 kPa is 250 W; over 0.8 x 0.5: 625 W
            W = gbd.calc.lube.pump(30, 500, 0.8, 0.5);
            tc.verifyEqual([W.P_hyd, W.P], [250, 625], 'RelTol', 1e-12);
            % the supply pump, overall efficiency 0.25, and the scavenge pump, 0.20
            tc.verifyEqual(gbd.calc.lube.pump(28.6018, 550, 1, 0.25).P, 1048.73, 'RelTol', 1e-4);
            tc.verifyEqual(gbd.calc.lube.pump(71.5045, 200, 1, 0.20).P, 1191.74, 'RelTol', 1e-4);
        end

        function testCooler(tc)
            C = gbd.calc.lube.cooler(18e3, 0.33, 2000, 100, 53, 0.72);
            tc.verifyEqual([C.T_in, C.eps], [127.2727273, 0.3671970624], 'RelTol', 1e-6);
            tc.verifyEqual([C.NTU, C.UA], [0.614807756, 405.773], 'RelTol', 1e-3);
            % nothing to reject
            C = gbd.calc.lube.cooler(0, 0.33, 2000, 100, 53, 0.72);
            tc.verifyEqual([C.T_in, C.eps, C.UA], [100, 0, 0]);
        end

        function testTank(tc)
            % 28.6018 L/min for 5 s, 0.02 L/h for 30 h
            V = gbd.calc.lube.tank(struct('Q', 28.6018, 't_dwell', 5, 'V_lines', 1.2, 'V_held', 1.0, ...
                'q_cons', 0.02, 't_flight', 30, 'V_reserve', 0.8, 'expansion', 0.10));
            tc.verifyEqual([V.V_dwell, V.V_cons, V.V_tank], [2.38348, 0.6, 6.64831], 'RelTol', 1e-5);
        end

        function testCoolerThatCannotReject(tc)
            % the function: oil no warmer than the air, more heat than the air can take
            C = gbd.calc.lube.cooler(18e3, 0.33, 2000, 50, 53, 0.72);
            tc.verifyTrue(isnan(C.UA));
            C = gbd.calc.lube.cooler(18e3, 0.33, 2000, 100, 53, 0.1);
            tc.verifyGreaterThan(C.eps, 1);
            tc.verifyTrue(isnan(C.UA));
            % the page: more air helps in the one case, warmer oil in the other
            S = gbd.calc.lube.spec();
            sets = {struct('mair_kgs', 0.05), struct('Tin_C', 50)};
            fields = {'mair_kgs', 'Tin_C'};
            for k = 1:2
                out = gbd.calc.lube.compute(withInputs(S, sets{k}));
                gbd.calc.validateOut(out, S);
                tc.verifyEqual(stateOf(out, 'cooler'), 'not_evaluated');
                tc.verifyNotEqual(out.headline.state, 'pass');
                w = out.warnings(strcmp({out.warnings.code}, 'lube_cooler_none'));
                tc.verifyEqual({w.field, w.severity}, {fields{k}, 'warning'});
                tc.verifyEmpty(valueOf(out, 'UA'));
            end
        end

        function testStudySystem(tc)
            % the heat of the set is that of the loss model, for every architecture
            S = gbd.calc.lube.spec();
            for code = {'M0', 'M1', 'M2', 'M3', 'M4'}
                res = designCase(code{1});
                D = gbd.calc.efficiency.designLosses(res);
                set = gbd.calc.lube.designSets(res);
                tc.assertNumElements(set, 1, code{1});
                t = set.values.lube_heat;
                tc.verifyEqual(sum(t.heat_W), D.Q_oil, 'RelTol', 1e-12, code{1});
                out = gbd.calc.lube.compute(withInputs(S, set.values));
                gbd.calc.validateOut(out, S);
                tc.verifyEqual(valueOf(out, 'Q_heat'), D.Q_oil / 1000, 'RelTol', 1e-12);
                flows = arrayfun(@(k) valueOf(out, sprintf('Q_%d', k)), 1:height(t));
                tc.verifyEqual(valueOf(out, 'Q_jets'), sum(flows), 'RelTol', 1e-12);
                % every bearing has its row, the windage goes with a mesh
                bearings = [D.items(strcmp({D.items.kind}, 'bearing')).count];
                tc.verifyEqual(sum(t.count(t.kind == 3)), sum(bearings), code{1});
                tc.verifyTrue(all(ismember(t.kind, [1 3])), code{1});
            end
        end

        function testALineTooNarrowGetsTheNextTube(tc)
            % by hand: 2.667 m/s in 18 mm. A tube of 1 inch leaves 25.4 - 1.8 = 23.6 mm and 1.551 m/s,
            % still above 1.5; one of 1 1/4 inch leaves 29.95 mm and 0.963 m/s
            S = gbd.calc.lube.spec();
            v = struct('lube_heat', S.inputs(strcmp({S.inputs.id}, 'lube_heat')).default);
            v0 = gbd.calc.lube.lineBores(v);
            v.lube_heat.heat_W = v.lube_heat.heat_W * 2.667 / v0(1).v0;
            % the smallest jets do not grow with the heat, so the flow is taken from the page
            B = gbd.calc.lube.lineBores(v);
            tc.verifyEqual({B.field}, {'ds_mm', 'dp_mm', 'dr_mm'});
            od = 25.4 * [1/4 5/16 3/8 1/2 5/8 3/4 1 5/4 3/2 7/4 2] - 1.8;
            for b = B
                need = b.from * sqrt(b.v0 / b.limit);       % the bore at the limit itself
                if b.v0 <= b.limit
                    tc.verifyEqual(b.to, b.from);
                    tc.verifyEqual(b.mass, 0);
                else
                    tc.verifyEqual(b.to, od(find(od >= need, 1)), 'AbsTol', 1e-9);
                    tc.verifyEqual(b.v, b.v0 * (b.from / b.to)^2, 'RelTol', 1e-12);
                    tc.verifyGreaterThan(b.mass, 0);
                end
            end
            tc.verifyGreaterThan(B(1).to, 18);
            % the bores do what they promise when the page takes them
            in = gbd.calc.defaults(S);
            in.lube_heat = v.lube_heat;
            for b = B
                in.(b.field) = b.to;
            end
            c = gbd.calc.lube.compute(in).checks;
            tc.verifyEqual([c(1:3).value], [B.v], 'RelTol', 1e-9);
            tc.verifyEqual({c(1:3).state}, {'pass', 'pass', 'pass'});
        end

        function testTheStudysPlanetaryMeshesShareTheirJets(tc)
            % the ring meshes run on the oil of the sun meshes: one row, a pair of jets each
            res = designCase('M1');
            t = gbd.calc.lube.designSets(res).values.lube_heat;
            tc.verifyEqual(t.count(t.kind == 1)', [1, res.R.best.t.N]);
            D = gbd.calc.efficiency.designLosses(res);
            mine = startsWith({D.items.part}, 'stage2') & ~strcmp({D.items.kind}, 'bearing');
            tc.verifyEqual(t.heat_W(2), sum([D.items(mine).P]), 'RelTol', 1e-12);
        end

        function testWarmerOilAsksForAPlainDesignAgain(tc)
            % warmer oil advised to a design with plain planet bearings, sized with the
            % cooler one: the action says that the design must be computed again; without
            % a plain bearing among the rows it does not
            S = gbd.calc.lube.spec();
            res = gbd.run(archCase('M4', 9000, 1500, 'planet_bearing', 'plain', 'T_oil_in_C', 55));
            tc.assertTrue(res.ok, res.message_en);
            set = gbd.calc.lube.designSets(res);
            for plain = [true false]
                if ~plain
                    set.values.lube_heat.Qmin_Lmin(:) = 0;
                end
                out = gbd.calc.lube.compute(withInputs(S, set.values));
                gbd.calc.validateOut(out, S);
                w = out.warnings(strcmp({out.warnings.field}, 'Tin_C'));
                tc.assertNumElements(w, 1);
                tc.verifyEqual(contains(w.action_en, 'calculate the design again'), plain, w.action_en);
                tc.verifyEqual(contains(w.action_tr, 'tasarımı yeniden hesapla'), plain, w.action_tr);
                tc.verifyEqual(contains(w.action_en, 'Plain bearing oil inlet'), plain);
            end
        end

        function testSmallestFlowOfAnItem(tc)
            % a plain bearing needs its own flow, not only that of its heat
            S = gbd.calc.lube.spec();
            in = gbd.calc.defaults(S);
            k = find(in.lube_heat.kind == 3, 1);
            in.lube_heat.Qmin_Lmin(k) = 2;
            out = gbd.calc.lube.compute(in);
            tc.verifyEqual(valueOf(out, sprintf('Q_%d', k)), 2 * in.lube_heat.count(k), 'RelTol', 1e-9);
        end

        function testJetWithoutAShareHasNoRow(tc)
            S = gbd.calc.lube.spec();
            for c = {0, 'dout_1', 'din_1'; 100, 'din_1', 'dout_1'}'
                out = gbd.calc.lube.compute(withInputs(S, struct('into_pct', c{1})));
                tc.verifyGreaterThan(valueOf(out, c{2}), 0);
                tc.verifyEmpty(valueOf(out, c{3}));
            end
        end

        function testHeatOfASplineIsNoted(tc)
            % the flow of a spline is the one entered, whatever its heat: a note with the
            % flow that would carry it, on one spline of two
            S = gbd.calc.lube.spec();
            in = gbd.calc.defaults(S);
            in.lube_heat{1, :} = [4, 3400, 2, 0];
            out = gbd.calc.lube.compute(in);
            w = out.warnings(strcmp({out.warnings.code}, 'lube_spline_heat'));
            tc.assertNumElements(w, 1);
            tc.verifyEqual({w.severity, w.field}, {'info', 'lube_heat'});
            tc.verifySubstring(w.msg_en, 'row 1 ');
            tc.verifySubstring(w.msg_en, '3,400 W');
            oil = gbd.calc.shared.oil('mil23699', 115);
            need = 3400 / (oil.rho * oil.cp * 30) * 6e4 / 2;
            tc.verifySubstring(w.action_en, gbd.ui.fmt(need, 'en', 'Round', 'up', 'Significant', 2));
            in.lube_heat.heat_W(1) = 0;
            out = gbd.calc.lube.compute(in);
            tc.verifyFalse(any(strcmp({out.warnings.code}, 'lube_spline_heat')));
        end

        function testBalanceOfThePage(tc)
            % the cooler takes the heat of the items and the pumps less that of the housing
            S = gbd.calc.lube.spec();
            in = withInputs(S, struct('Ahouse_m2', 0.5));
            out = gbd.calc.lube.compute(in);
            v = @(id) valueOf(out, id);
            tc.verifyEqual(v('Q_house'), 12 * 0.5 * (115 - 53) / 1000, 'RelTol', 1e-12);
            tc.verifyEqual(v('Q_cool'), v('Q_heat') + v('P_pumps') - v('Q_house'), 'RelTol', 1e-12);
            tc.verifyEqual(v('Q_need'), 1.1 * v('Q_jets'), 'RelTol', 1e-12);
            tc.verifyEqual(v('Q_pump'), 1.3 * v('Q_need'), 'RelTol', 1e-12);
            tc.verifyEqual(v('dp_pump'), 400 + in.dpcomp_kPa + v('dp_p'), 'RelTol', 1e-12);
            tc.verifyEqual(v('V_d'), v('Q_pump') * 1000 / in.npump_rpm / 0.85, 'RelTol', 1e-12);
            % heat without a jet of its own warms the oil and adds no flow
            before = [v('Q_jets'), v('Q_heat')];
            in.lube_heat(end + 1, :) = {5, 1000, 1, 0};
            out = gbd.calc.lube.compute(in);
            tc.verifyEqual([valueOf(out, 'Q_jets'), valueOf(out, 'Q_heat')], before + [0, 1], 'RelTol', 1e-12);
            % a housing that sheds all of it needs no cooler
            in.Ahouse_m2 = 10;
            in.khouse = 50;
            out = gbd.calc.lube.compute(in);
            tc.verifyEqual([valueOf(out, 'Q_cool'), valueOf(out, 'UA')], [0, 0]);
            tc.verifyEqual(stateOf(out, 'cooler'), 'pass');
        end

        function testTransitionIsNoted(tc)
            S = gbd.calc.lube.spec();
            in = gbd.calc.defaults(S);
            seen = false(1, 2);
            for d = 8:4:60                      % the return line passes 2300 to 4000
                in.dr_mm = d;
                out = gbd.calc.lube.compute(in);
                Re = valueOf(out, 'Re_r');
                w = out.warnings(strcmp({out.warnings.code}, 'lube_transition') ...
                    & strcmp({out.warnings.field}, 'dr_mm'));
                noted = ~isempty(w);
                tc.verifyEqual(noted, Re >= 2300 && Re <= 4000);
                if noted
                    tc.verifyEqual(w.severity, 'info');
                end
                seen(1 + noted) = true;
            end
            tc.verifyEqual(seen, [true true]);
        end

        function testTextsHoldNoRawSymbols(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            T = gbd.lib.readLibrary(fullfile(root, 'data', 'strings', 'lube.csv'), {});
            for k = 1:height(T)
                if ~contains(T.id(k), '_formula_')
                    tc.verifyEmpty(notationLeaks(T.tr(k)), char(T.id(k)));
                    tc.verifyEmpty(notationLeaks(T.en(k)), char(T.id(k)));
                end
            end
        end
    end
end

function p = earlier()
% The oil and jets of that calculation at 115 °C.
p = struct('rho', 1003.5 * (1 - 7e-4 * 100), 'cp', 2000, 'dT', 30, 'dp_jet', 400, 'Cd', 0.70, ...
    'd_min', 0.6, 'd_max', 2.0, 'into_mesh', 0.3, 'Q_min', 0.20, 'Q_spline', 0.15);
end

function r = ofRe(Re, rough)
% A pipe of 10 mm and 1 mm²/s at the Reynolds number Re.
r = gbd.calc.lube.pipe(Re * 1e-6 * pi * 0.01 / 4 * 6e4, 10, 1, 10 * rough, 1, 1000);
end

function in = withInputs(S, values)
% The defaults with some values changed.
in = gbd.calc.defaults(S);
for f = reshape(fieldnames(values), 1, [])
    in.(f{1}) = values.(f{1});
end
end

function x = valueOf(out, id)
x = [out.rows(strcmp({out.rows.id}, id)).value];
end

function s = stateOf(out, id)
s = out.checks(strcmp({out.checks.id}, id)).state;
end
