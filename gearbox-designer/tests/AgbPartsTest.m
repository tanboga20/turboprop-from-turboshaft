classdef AgbPartsTest < matlab.unittest.TestCase
    %AGBPARTSTEST The accessory gearbox in the lists the calculators take their inputs from
    %   (gbd.agb.parts, gbd.agb.jointSets, gbd.arch.parts and the designSets with 'all').
    %   Independent checks: the calculators, which have their own formulas or the ones of the
    %   reducer, give the results of the box again.

    properties (TestParameter)
        engine = {'study_t700', 't56_a1', 'ct7_9'}
        both = {'gearpair', 'shaft', 'bearing', 'fits', 'stack', 'toothfea', 'shafthub', 'bolt', 'lube'}
    end

    methods (Test)
        function testPartsWithoutTheFlagAreUnchanged(tc)
            for code = {'M0', 'M1', 'M2', 'M3', 'M4'}
                res = designCase(code{1});
                P = gbd.arch.parts(res);
                tc.verifyTrue(isequaln(gbd.arch.parts(res, 'all'), P), code{1});
                tc.verifyTrue(isequaln(gbd.arch.parts(res, 'reducer'), P), code{1});
            end
            [with, alone] = deal(agbDesign('study_t700'), designCase('M1'));
            tc.verifyTrue(isequaln(gbd.arch.parts(with), gbd.arch.parts(alone)), 'only when asked for');
            all = gbd.arch.parts(with, 'all');
            for f = {'meshes', 'shafts', 'bearings'}
                old = gbd.arch.parts(alone).(f{1});
                tc.verifyTrue(isequaln(all.(f{1})(1:numel(old)), old), 'the reducer comes first');
                tc.verifyGreaterThan(numel(all.(f{1})), numel(old));
            end
            tc.verifyTrue(isequaln(all.planetary, gbd.arch.parts(alone).planetary));
        end

        function testSetsWithoutTheFlagAreUnchanged(tc, both)
            of = str2func(['gbd.calc.' both '.designSets']);
            [with, alone] = deal(agbDesign('study_t700'), designCase('M1'));
            old = of(alone);
            tc.verifyTrue(isequaln(of(with), old), 'only when asked for');
            tc.verifyTrue(isequaln(of(alone, 'all'), old), 'no box, no sets of it');
            tc.verifyEmpty(of([], 'all'));
            all = of(with, 'all');
            tc.verifyGreaterThan(numel(all), numel(old));
            tc.verifyTrue(isequaln(reshape(all(1:numel(old)), 1, []), reshape(old, 1, [])));
        end

        function testGearPairGivesTheNumbersOfTheBoxAgain(tc, engine)
            res = agbDesign(engine);
            [S, sets] = setsOf('gearpair', res);
            tc.assertNumElements(sets, numel(res.agb.meshes));
            P = gbd.arch.parts(res, 'all');
            mine = P.meshes(strcmp({P.meshes.entry}, 'agb.gears'));
            tc.verifyEqual(arrayfun(@(m) m.life.basis, mine, 'UniformOutput', false), ...
                repmat({'full'}, 1, numel(sets)), 'an accessory gear turns with its full torque all its life');
            for j = 1:numel(sets)
                out = gbd.calc.gearpair.compute(withSet(S, sets(j)));
                e = entryOf(res.agb.trace, 'agb.gears');
                [T, what] = deal(e.outputs, sets(j).label_en);
                tc.verifyEqual(checkValue(out, 'S_H'), valueOf(T, sprintf('S_H,%d', j)), 'RelTol', 1e-9, what);
                S_F = min(checkValue(out, 'S_F1'), checkValue(out, 'S_F2'));
                tc.verifyEqual(S_F, valueOf(T, sprintf('S_F,%d', j)), 'RelTol', 1e-9, what);
                tc.verifyEqual(rowValue(out, 'Ft'), valueOf(T, sprintf('F_t%d', j)), 'RelTol', 1e-9, what);
                tc.verifyEqual(rowValue(out, 'v'), valueOf(T, sprintf('v_%d', j)), 'RelTol', 1e-9, what);
                % a jammed accessory is judged as in the box: 1 at flank and root, and it says so
                for id = {'S_H_st', 'S_F1_st', 'S_F2_st'}
                    c = out.checks(strcmp({out.checks.id}, id{1}));
                    tc.verifyEqual({c.limit, c.state}, {1, 'pass'}, [what ' ' id{1}]);
                    tc.verifySubstring(c.reason_en, 'jammed accessory');
                end
            end
            sets = gbd.calc.gearpair.designSets(res);       % the reducer keeps one limit for both
            out = gbd.calc.gearpair.compute(withSet(S, sets(1)));
            tc.verifyEqual(out.checks(strcmp({out.checks.id}, 'S_H_st')).limit, res.R.in.SH_min);
        end

        function testShaftGivesTheNumbersOfTheBoxAgain(tc, engine)
            res = agbDesign(engine);
            [S, sets] = setsOf('shaft', res);
            own = find([res.agb.shafts.own]);
            tc.assertNumElements(sets, numel(own));
            for j = 1:numel(sets)
                out = gbd.calc.shaft.compute(withSet(S, sets(j)));
                s = res.agb.shafts(own(j)).s;
                what = sets(j).label_en;
                tc.verifyEqual(rowValue(out, 'n_f'), s.sh.n_f, 'RelTol', 1e-9, what);
                tc.verifyEqual(rowValue(out, 'n_y'), s.sh.n_yield, 'RelTol', 1e-9, what);
                tc.verifyEqual(rowValue(out, 'n_u'), s.sh.n_ult, 'RelTol', 1e-9, what);
                tc.verifyEqual(rowValue(out, 'n_crit'), s.n_cr, 'RelTol', 1e-9, what);
            end
        end

        function testBearingGivesTheNumbersOfTheBoxAgain(tc, engine)
            res = agbDesign(engine);
            [S, sets] = setsOf('bearing', res);
            all = arrayfun(@(x) reshape(x.b.brg, 1, []), res.agb.shafts([res.agb.shafts.own]), 'UniformOutput', false);
            all = [all{:}];
            tc.assertNumElements(sets, numel(all));
            for j = 1:numel(sets)
                b = all(j);
                out = gbd.calc.bearing.compute(withSet(S, sets(j)));
                what = sets(j).label_en;
                % the same forces on the axle, and a bearing no smaller than the one needed
                tc.verifyEqual(sets(j).values.load_spectrum{1, 2:3}, [b.Fr, b.Fa], 'RelTol', 1e-12, what);
                if b.Fr > 0
                    tc.verifyLessThanOrEqual(rowValue(out, 'C_req'), b.C * (1 + 1e-9), what);
                    tc.verifyGreaterThanOrEqual(b.life, res.R.in.L10_req, what);
                    pick = gbd.calc.bearing.choose(sets(j).values);      % the page takes the same one
                    if strcmp(pick.result, 'standard')
                        tc.verifyEqual(b.designation, char(pick.designation), what);
                    end
                end
                if strcmp(b.type, 'cyl_roller')
                    tc.verifyEqual(checkValue(out, 'tilt'), 1000 * b.tilt, 'RelTol', 1e-9, what);
                    tc.verifyNotEqual(out.checks(strcmp({out.checks.id}, 'tilt')).state, 'finding', what);
                end
            end
        end

        function testSplinesAndBoltsAreTheOnesOfTheBox(tc, engine)
            res = agbDesign(engine);
            [S, sets] = setsOf('shafthub', res);
            known = find(~arrayfun(@(a) isempty(a.q.spline), res.agb.duties));
            tc.assertNumElements(sets, numel(known) + 2 * ~isempty(res.agb.quill));
            for j = 1:numel(known)
                a = res.agb.duties(known(j));
                out = gbd.calc.shafthub.compute(withSet(S, sets(j)));
                tc.verifyEqual(checkValue(out, 'spline_pressure'), a.q.p, 'RelTol', 1e-9, sets(j).label_en);
                tc.verifySubstring(sets(j).label_en, a.name_en);
            end
            for s = sets
                out = gbd.calc.shafthub.compute(withSet(S, s));
                tc.verifyFalse(any(strcmp({out.checks.state}, 'finding')), s.label_en);
            end
            [S, sets] = setsOf('bolt', res);
            M = res.agb.mount;
            tc.assertNumElements(sets, 1);
            for s = sets
                tc.verifyEqual(s.values.FA_N, M.F);
                tc.verifyEqual({s.values.thread, s.values.strength_class}, {M.thread, M.class});
                gbd.calc.validateOut(gbd.calc.bolt.compute(withSet(S, s)), S);
            end
        end

        function testHeatOfTheBoxIsThatOfItsLosses(tc, engine)
            res = agbDesign(engine);
            [~, sets] = setsOf('lube', res);
            tc.assertNumElements(sets, 1);
            t = sets.values.lube_heat;
            tc.verifyEqual(sum(t.heat_W), sum([res.agb.losses.items.P]), 'RelTol', 1e-12);
            tc.verifyEqual(sum(t.kind == 1), numel(res.agb.meshes), 'a jet for each mesh');
            tc.verifyTrue(all(ismember(t.kind, [1 3])), 'the windage goes with a mesh');
        end

        function testEveryAccessoryPartHasASet(tc, engine)
            res = agbDesign(engine);
            entries = {res.agb.trace.id};
            for c = {'gearpair', 'shaft', 'bearing', 'shafthub', 'bolt', 'lube', 'fits'}
                S = gbd.calc.(c{1}).spec();
                sets = S.fromDesign(res);
                box = startsWith({sets.label_en}, 'AGB: ');
                tc.verifyEqual(startsWith({sets.label_tr}, 'AGB: '), box, c{1});
                tc.verifyTrue(any(box), c{1});
                tc.verifyFalse(any(contains([{sets.label_en}, {sets.label_tr}], '%')), c{1});
                % one label for one part, and every value names its step
                tc.verifyNumElements(unique({sets(box).label_en}), nnz(box), c{1});
                tc.verifyNumElements(unique({sets(box).label_tr}), nnz(box), c{1});
                for s = sets(box)
                    tc.verifyEqual(fieldnames(s.entry), fieldnames(s.values), s.label_en);
                    tc.verifyTrue(all(ismember(struct2cell(s.entry), entries)), s.label_en);
                end
            end
        end

        function testRootFeaOfAnAccessoryGear(tc)
            tc.assumeTrue(gbd.calc.shared.toolbox('pde').ok, 'the toolbox is needed');
            res = agbDesign('study_t700');
            [S, sets] = setsOf('toothfea', res);
            tc.assertNumElements(sets, 2 * numel(res.agb.meshes));
            out = gbd.calc.toothfea.compute(withSet(S, sets(1)));
            gbd.calc.validateOut(out, S);
            tc.verifyNotEqual(out.headline.state, 'not_evaluated');
        end

        function testSelectionsOfTheReducerStay(tc)
            % a bearing calculation of the box changes no part of the plan
            res = agbDesign('study_t700');
            sets = gbd.calc.bearing.designSets(res, 'all');
            for k = [1, numel(sets)]
                in = withSet(gbd.calc.bearing.spec(), sets(k));
                out = gbd.calc.bearing.compute(in);
                got = gbd.cad.bearingSelections(in, out, res);
                tc.verifyEqual(isempty(got), k > 1, sets(k).label_en);
            end
        end
    end
end

function [S, sets] = setsOf(calc, res)
% The calculator and the sets of the accessory gearbox alone.
S = gbd.calc.(calc).spec();
of = str2func(['gbd.calc.' calc '.designSets']);
sets = of(res, 'all');
sets = reshape(sets(numel(of(res)) + 1:end), 1, []);
end

function x = checkValue(out, id)
% The value of a check of a calculator.
x = out.checks(strcmp({out.checks.id}, id)).value;
end
