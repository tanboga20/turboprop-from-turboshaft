classdef StackCalcTest < matlab.unittest.TestCase
    %STACKCALCTEST The tolerance stack calculator: the chain by worst case, RSS and Monte
    %   Carlo, the backlash, axial and shim templates, the user's table and its faults, the
    %   effect of temperature and the backlash chains of a design (gbd.calc.stack).

    methods (Test)

        function testBasics(tc)
            S = gbd.calc.stack.spec();
            shim = struct('stack_template', 'shim');
            own = struct('stack_template', 'custom');
            bad = struct('field', {'z1', 'mn_mm', 'Esns1_um', 'Tsn2_um', 'nMC', 'LH_mm', 'step_mm', 'chain'}, ...
                'value', {[], 0, 5, -1, NaN, [], 0, []}, 'set', {[], [], [], [], [], shim, shim, own});
            verifyCalcBasics(tc, S, @gbd.calc.stack.compute, bad);
            % each template computes, passes and draws with the page's values
            for kind = {'axial', 'shim', 'custom'}
                in = gbd.calc.defaults(S);
                in.stack_template = kind{1};
                out = gbd.calc.stack.compute(in);
                gbd.calc.validateOut(out, S);
                tc.verifyEqual(out.headline.state, 'pass', kind{1});
                tc.verifyEmpty(out.warnings, kind{1});
                for k = 1:2
                    tc.verifyNotEmpty(out.figures{k}(newAxes(tc), 'tr'), kind{1});
                end
            end
        end

        function testBacklashChain(tc)
            % by hand: k_j = 2 sin(alpha_t) cos(beta_b) = 0.68404; middle 195 cos(20°);
            % worst case 35 cos(20°) + k_j (10 + 6 + 7) about it; RSS the root of
            % (15 cos 20°)² + (20 cos 20°)² + (10 k_j)² + (6 k_j)² + (7 k_j)²
            [T, info] = gbd.calc.stack.templates('backlash', pair());
            S = gbd.calc.stack.chain(T);
            tc.verifyEqual(height(T), 5);
            tc.verifyEqual(info.kj, 0.68404, 'AbsTol', 1e-5);
            tc.verifyEqual(1000 * S.nominal, 183.2401, 'AbsTol', 1e-3);
            tc.verifyEqual(1000 * S.wc, [134.6179 231.8623], 'AbsTol', 1e-3);
            tc.verifyEqual(1000 * diff(S.rss) / 2, 25.2676, 'AbsTol', 1e-3);
            tc.verifyEqual(S.mean, S.nominal, 'AbsTol', 1e-12);
            tc.verifyEqual(sum(S.share), 1, 'AbsTol', 1e-12);
            % the page's defaults are this chain
            out = gbd.calc.stack.compute(gbd.calc.defaults(gbd.calc.stack.spec()));
            tc.verifyEqual(1000 * out.headline.value, 134.6179, 'AbsTol', 1e-3);
            tc.verifyEqual(1000 * rowValue(out, 'rss_min'), 183.2401 - 25.2676, 'AbsTol', 1e-3);
        end

        function testMonteCarloAgreesWithRss(tc)
            T = gbd.calc.stack.templates('backlash', pair());
            state = rng();
            S = gbd.calc.stack.chain(T, struct('lo', 0.16, 'hi', 0.21, 'nMC', 1e5));
            tc.verifyEqual(rng(), state, 'the random state of the session');
            tc.verifyEqual([S.mc.p00135, S.mc.p99865], S.rss, 'RelTol', 0.02);
            tc.verifyEqual(S.mc.mean, S.mean, 'RelTol', 1e-3);
            tc.verifyEqual(S.mc.std, diff(S.rss) / 6, 'RelTol', 0.01);
            % the part outside the range as the normal distribution gives it
            z = ([0.16 0.21] - S.mean) / (diff(S.rss) / 6);
            tc.verifyEqual(S.mc.ppm, 1e6 * (erfc(-z(1) / sqrt(2)) + erfc(z(2) / sqrt(2))) / 2, 'RelTol', 0.1);
            tc.verifyEqual(gbd.calc.stack.chain(T, struct('lo', 0.16, 'hi', 0.21)), S);
        end

        function testMonteCarloPointsAreNamedInFull(tc)
            % the per cent sign of the two points stays in the names of their rows
            out = gbd.calc.stack.compute(gbd.calc.defaults(gbd.calc.stack.spec()));
            r = out.rows(startsWith({out.rows.id}, 'mc_p') & ~strcmp({out.rows.id}, 'mc_ppm'));
            verifySays(tc, r(1).label_tr, {'%0,135', 'rastgele'});
            verifySays(tc, r(2).label_tr, {'%99,865', 'rastgele'});
            verifySays(tc, r(1).label_en, {'0.135 %', 'random'});
            verifySays(tc, r(2).label_en, {'99.865 %', 'random'});
        end

        function testUniformBand(tc)
            S = gbd.calc.stack.chain(rowsOf(10, 0.3, -0.3, 1, 'uniform'));
            tc.verifyEqual(S.mc.std, 0.3 / sqrt(3), 'RelTol', 0.01);
            tc.verifyGreaterThanOrEqual(S.mc.p00135, S.wc(1));
        end

        function testShimCount(tc)
            % needed range 0.34 mm = 2 (0.05 + 0.05) + 2 0.07, step 0.05: 7 steps, 8 shims
            g = struct('LH', 120, 'tLH', 0.05, 'LS', 79, 'tLS', 0.05, 'B', 20, 'tB', 0.07, 'gset', 0.1, 'step', 0.05);
            [T, info] = gbd.calc.stack.templates('shim', g);
            tc.verifyEqual([info.tmin info.tmax], [0.8 1.14], 'AbsTol', 1e-12);
            tc.verifyEqual(gbd.calc.stack.chain(T).wc, [0.8 1.14], 'AbsTol', 1e-12);
            tc.verifyEqual(info.n, 8);
            g.step = 0.34;                  % exactly one step: the two ends
            [~, info] = gbd.calc.stack.templates('shim', g);
            tc.verifyEqual(info.n, 2);
            [g.tLH, g.tLS, g.tB] = deal(0);
            [~, info] = gbd.calc.stack.templates('shim', g);
            tc.verifyEqual(info.n, 1);
        end

        function testDegenerateChains(tc)
            S = gbd.calc.stack.spec();
            base = gbd.calc.defaults(S);
            base.stack_template = 'custom';
            blank = base.chain;
            blank{:, :} = NaN;

            % a blank row between filled ones is skipped and the names keep their places
            in = base;
            in.chain{2, :} = NaN;
            out = gbd.calc.stack.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(rowValue(out, 'nominal'), 50 - 4.8, 'AbsTol', 1e-12);
            shares = {out.rows(startsWith({out.rows.id}, 'share_')).id};
            tc.verifyEqual(shares, {'share_row1', 'share_row3'});

            % no filled row, half a row, a wrong distribution, crossed limits: said on the
            % table, nothing passes
            half = base.chain;
            half.coef(2) = NaN;
            code = base.chain;
            code.dist(1) = 3;
            crossed = base.chain;
            [crossed.upper(1), crossed.lower(1)] = deal(-0.1, 0.1);
            cases = {blank, 'stack_table_empty'; base.chain([], :), 'stack_table_empty'; ...
                half, 'stack_table_cell'; code, 'stack_table_cell'; crossed, 'stack_table_order'};
            for k = 1:size(cases, 1)
                in = base;
                in.chain = cases{k, 1};
                out = gbd.calc.stack.compute(in);
                gbd.calc.validateOut(out, S);
                w = warningsOn(out, 'chain');
                tc.verifyEqual({w.code}, cases(k, 2));
                tc.verifyEqual(checkOf(out, 'lower').state, 'not_evaluated');
                tc.verifyNotEqual(out.headline.state, 'pass');
                tc.verifyEmpty(out.figures);
            end

            % one row without tolerance: every method gives the size itself
            in = base;
            in.chain = blank;
            in.chain{1, :} = [2 0 0 1 1];
            out = gbd.calc.stack.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual([rowValue(out, 'wc_min'), rowValue(out, 'rss_max'), rowValue(out, 'mc_p99865')], [2 2 2]);
            tc.verifyEqual([rowValue(out, 'mc_std'), rowValue(out, 'mc_ppm')], [0 0]);
            tc.verifyNotEmpty(out.figures{1}(newAxes(tc), 'en'));

            % one row with a tolerance has the whole share
            in.chain{1, :} = [2 0.1 -0.1 1 1];
            tc.verifyEqual(rowValue(gbd.calc.stack.compute(in), 'share_row1'), 100);

            % a gap below zero is a finding, not a pass
            in.chain{1, :} = [-1 0.1 -0.1 1 1];
            out = gbd.calc.stack.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(out.headline.value, -1.1, 'AbsTol', 1e-12);
            tc.verifyEqual(checkOf(out, 'lower').state, 'finding');
            w = warningsOn(out, 'chain');
            tc.verifyEqual({w.code}, {'stack_low'});
            tc.verifyEqual(rowValue(out, 'mc_ppm'), 1e6);

            % no rows at all in the chain itself
            tc.verifyTrue(isnan(gbd.calc.stack.chain(rowsOf([], [], [], [], 'normal')).nominal));

            % the range asked for crossed
            in = base;
            [in.lo_mm, in.hi_mm] = deal(1, 0.5);
            out = gbd.calc.stack.compute(in);
            gbd.calc.validateOut(out, S);
            w = warningsOn(out, 'hi_mm');
            tc.verifyEqual({w.code}, {'stack_window'});
            tc.verifyEqual(checkOf(out, 'upper').state, 'not_evaluated');
        end

        function testAdviceReachesTheRange(tc)
            % the value an action names, entered as shown, brings the check to a pass
            S = gbd.calc.stack.spec();
            sets = {struct('lo_mm', 0.2), 'Esns2_um', 'lower'
                struct('hi_mm', 0.2), 'Esns2_um', 'upper'
                struct('stack_template', 'axial', 'lo_mm', 0.5, 'TH_C', 120), 'LH_mm', 'lower'
                struct('stack_template', 'axial', 'hi_mm', 0.5), 'LH_mm', 'upper'
                struct('stack_template', 'shim', 'lo_mm', 0.5, 'stack_criterion', 'rss'), 'LH_mm', 'lower'};
            for k = 1:size(sets, 1)
                in = withSet(S, struct('values', sets{k, 1}));
                out = gbd.calc.stack.compute(in);
                tc.verifyEqual(checkOf(out, sets{k, 3}).state, 'finding');
                w = warningsOn(out, sets{k, 2});
                tc.assertNumElements(w, 1);
                x = regexp(w.action_en, '([-−]?[\d.,]*\d) (µm|mm)', 'tokens', 'once');
                in.(sets{k, 2}) = gbd.ui.parseNum(x{1}, 'en');
                out = gbd.calc.stack.compute(in);
                tc.verifyEqual(out.headline.state, 'pass', w.action_en);
            end
            % a band wider than the range: the tolerance with the largest share, narrower
            in = withSet(S, struct('values', struct('lo_mm', 0.16, 'hi_mm', 0.2)));
            w = gbd.calc.stack.compute(in).warnings;
            tc.verifyEqual({w.field}, {'Tsn2_um', 'Tsn2_um'});
            verifySays(tc, {w(1).action_tr, w(1).action_en}, {struct('tr', 'azalt', 'en', 'reduce'), ...
                struct('tr', 'çarkın diş kalınlığı', 'en', 'tooth thickness of the gear')});
            % a limit the allowance cannot reach: the limit itself
            in = withSet(S, struct('values', struct('lo_mm', 5)));
            w = gbd.calc.stack.compute(in).warnings;
            tc.verifyEqual({w.field}, {'lo_mm'});
            in = withSet(S, struct('values', struct('hi_mm', 0.05, 'lo_mm', -1)));
            w = gbd.calc.stack.compute(in).warnings;
            tc.verifyEqual({w.field}, {'hi_mm'});
        end

        function testRssCriterionWarnsOfAUniformContributor(tc)
            S = gbd.calc.stack.spec();
            in = withSet(S, struct('values', struct('stack_template', 'custom', 'stack_criterion', 'rss')));
            out = gbd.calc.stack.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual({out.warnings.code}, {'stack_rss_uniform'});
            tc.verifyEqual(out.headline.value, rowValue(out, 'rss_min'));
        end

        function testTemperatureMovesTheBacklash(tc)
            % by hand: an A357 housing (21.5e-6) and steel gears (11.9e-6), both at 120 °C:
            % 0.68404 145.974 mm 9.6e-6 100 = 0.09586 mm wider; at -40 °C 0.0575 mm narrower
            S = gbd.calc.stack.spec();
            in = gbd.calc.defaults(S);
            aw = 141 / cosd(15);
            still = gbd.calc.stack.compute(in);
            [in.TH_C, in.TG_C] = deal(120);
            hot = gbd.calc.stack.compute(in);
            tc.verifyEqual(rowValue(hot, 'aw'), aw, 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(hot, 'thermal'), 0.09586, 'AbsTol', 1e-5);
            tc.verifyEqual(hot.headline.value - still.headline.value, rowValue(hot, 'thermal'), 'AbsTol', 1e-12);
            tc.verifyEqual(rowValue(still, 'thermal'), 0);
            [in.TH_C, in.TG_C] = deal(-40);
            tc.verifyEqual(rowValue(gbd.calc.stack.compute(in), 'thermal'), -0.0575, 'AbsTol', 1e-4);
            % the linear chain against the exact backlash of the gear pair page with the
            % centre distance moved as much
            v = gearpairInputs(in);
            v.Aa_mm = aw * 9.6e-6 * -60;
            tc.verifyEqual(rowValue(gbd.calc.stack.compute(in), 'nominal'), ...
                rowValue(gbd.calc.gearpair.compute(v), 'jn'), 'RelTol', 0.01);
            % an internal pair opens when its centre distance shrinks
            in.pair_type = 'internal';
            tc.verifyGreaterThan(rowValue(gbd.calc.stack.compute(in), 'thermal'), 0);
            v = gearpairInputs(in);
            v.Aa_mm = 79 / cosd(15) * 9.6e-6 * -60;
            tc.verifyEqual(rowValue(gbd.calc.stack.compute(in), 'nominal'), ...
                rowValue(gbd.calc.gearpair.compute(v), 'jn'), 'RelTol', 0.01);
        end

        function testInternalPairWithCloseToothNumbersIsNoted(tc)
            % the tips clash (the trochoid check of the gear pair tool): a note, the chain
            % is computed; none for the pairs of the designs
            S = gbd.calc.stack.spec();
            for z = [31 33; 31 32; 60 61; 60 66]'
                in = withSet(S, struct('values', struct('pair_type', 'internal', 'z1', z(1), 'z2', z(2), 'beta_deg', 0)));
                out = gbd.calc.stack.compute(in);
                gbd.calc.validateOut(out, S);
                w = out.warnings(strcmp({out.warnings.code}, 'stack_tip_clash'));
                tc.assertNumElements(w, 1, sprintf('%d/%d', z));
                tc.verifyEqual({w.severity, w.field}, {'info', 'z2'});
                tc.verifySubstring(w.action_en, gbd.ui.str('tool_calc_gearpair_title', 'en'));
                tc.verifyNotEqual(out.headline.state, 'not_evaluated');
            end
            for code = {'M1', 'M2', 'M4'}
                for s = gbd.calc.stack.designSets(designCase(code{1}))
                    out = gbd.calc.stack.compute(withSet(S, s));
                    tc.verifyFalse(any(strcmp({out.warnings.code}, 'stack_tip_clash')), [code{1} ' ' s.label_en]);
                end
            end
        end

        function testPairsWithoutAGeometry(tc)
            S = gbd.calc.stack.spec();
            in = withSet(S, struct('values', struct('pair_type', 'internal', 'z2', 31)));
            out = gbd.calc.stack.compute(in);
            gbd.calc.validateOut(out, S);
            w = warningsOn(out, 'z2');
            tc.verifyEqual({w.code}, {'stack_internal_teeth'});
            in = withSet(S, struct('values', struct('z1', 12, 'z2', 12, 'x1', -1, 'x2', -1, 'beta_deg', 0)));
            out = gbd.calc.stack.compute(in);
            gbd.calc.validateOut(out, S);
            w = warningsOn(out, 'x2');
            tc.verifyEqual({w.code}, {'stack_shift'});
            verifySays(tc, {w.action_tr, w.action_en}, {struct('tr', 'artır', 'en', 'Raise')});
        end

        function testTheSummarySaysWhetherTheResultIsEnough(tc)
            % both methods with their numbers, then the limit that is missed, or none
            S = gbd.calc.stack.spec();
            run = @(v) gbd.calc.stack.compute(withSet(S, struct('values', v)));
            said = @(out) {out.summary_tr, out.summary_en};
            out = run(struct());
            verifySays(tc, said(out), {rowValue(out, 'wc_min'), rowValue(out, 'wc_max'), rowValue(out, 'rss_min'), ...
                rowValue(out, 'rss_max'), struct('tr', 'kapanmaz', 'en', 'does not close')});
            verifySays(tc, said(run(struct('lo_mm', 0.1))), {struct('tr', 'sınırların içindedir', 'en', 'within the limits')});
            verifySays(tc, said(run(struct('lo_mm', 0.2))), {0.2, struct('tr', 'yetmez', 'en', 'not enough')});
            verifySays(tc, said(run(struct('hi_mm', 0.2))), {0.2, struct('tr', 'fazladır', 'en', 'too much')});
            out = run(struct('stack_template', 'shim'));
            verifySays(tc, said(out), {rowValue(out, 'shim_n'), rowValue(out, 'shim_min'), rowValue(out, 'shim_max'), 0.05});
            d = S.inputs(strcmp({S.inputs.id}, 'z1'));
            verifySays(tc, said(run(struct('z1', []))), {struct('tr', d.label_tr, 'en', d.label_en)});
        end

        function testAResultAtItsLimitIsNotBelowIt(tc)
            % 120 - 0,05 - 79,7 - 0,05 - 2 x 20 is 0,2 mm but for the binary error of the
            % sum: the limit 0,2 mm is met, the largest result 0,64 mm too
            S = gbd.calc.stack.spec();
            in = withSet(S, struct('values', struct('stack_template', 'axial', 'lo_mm', 0.2, 'hi_mm', 0.64)));
            out = gbd.calc.stack.compute(in);
            tc.verifyEqual(rowValue(out, 'wc_min'), 0.2, 'AbsTol', 1e-9);
            tc.verifyEqual({out.checks.state}, {'pass', 'pass'});
            in.lo_mm = 0.2001;
            tc.verifyEqual(checkOf(gbd.calc.stack.compute(in), 'lower').state, 'finding');
        end

        function testEveryInputSaysWhatItIs(tc)
            for d = gbd.calc.stack.spec().inputs
                tc.verifyNotEmpty(gbd.calc.helpText('calc.stack', d, 'tr'), d.id);
                tc.verifyNotEmpty(gbd.calc.helpText('calc.stack', d, 'en'), d.id);
            end
        end

        function testStudyStageOne(tc)
            % the parallel stage and the two meshes of the planetary stage; the nominal
            % backlash is that of the gear pair page at the same deviations
            sets = gbd.calc.stack.designSets(designCase('M1'));
            tc.verifySize(sets, [1 3]);
            S = gbd.calc.stack.spec();
            for k = 1:3
                tc.verifyTrue(all(ismember(fieldnames(sets(k).values), {S.inputs.id})));
                tc.verifySubstring(sets(k).label_tr, 'varsayım');
                tc.verifySubstring(sets(k).label_en, 'assumed');
                tc.verifyFalse(isfield(sets(k).entry, 'Esns1_um'), 'an assumption has no trace entry');
                in = withSet(S, sets(k));
                out = gbd.calc.stack.compute(in);
                gbd.calc.validateOut(out, S);
                tc.verifyEqual(out.headline.state, 'pass', sets(k).label_en);
                tc.verifyEqual(rowValue(out, 'nominal'), rowValue(gbd.calc.gearpair.compute(gearpairInputs(in)), 'jn'), ...
                    'RelTol', 0.01, sets(k).label_en);
            end
            tc.verifyEqual({sets(1).values.pair_type, sets(3).values.pair_type}, {'external', 'internal'});
        end

        function testAllowancesAreAskedForAnotherEngine(tc)
            % another engine's design: the teeth come from it, the tooth thickness allowances
            % and the centre distance tolerance do not; the page asks for them
            res = designCase('M1');
            res.params.engine_id = 't56_a1';
            S = gbd.calc.stack.spec();
            for s = gbd.calc.stack.designSets(res)
                for id = {'Esns1_um', 'Tsn1_um', 'Esns2_um', 'Tsn2_um', 'Aa_um'}
                    tc.verifyEmpty(s.values.(id{1}), id{1});
                end
                tc.verifySubstring(s.label_en, 'blank');
                out = gbd.calc.stack.compute(withSet(S, s));
                gbd.calc.validateOut(out, S);
                tc.verifyEqual(out.headline.state, 'not_evaluated', s.label_en);
                tc.verifyNotEmpty(warningsOn(out, 'Esns1_um'));
            end
        end

        function testTheChainOnThePageInTheFileAndTheSheet(tc)
            % the table with blank rows and negative cells: shown and computed on the page,
            % saved and read back, and in the cells of the exported sheet
            S = gbd.calc.stack.spec();
            C = gbd.tools.catalog();
            entry = C(strcmp({C.id}, 'calc.stack'));
            fig = uifigure('Visible', 'off');
            tc.addTeardown(@() delete(fig));
            page = gbd.tools.CalcPage(uipanel(fig), StubContext(), entry);
            setInput(page, 'stack_template', 'custom');
            cells = page.Fields.chain.Data;
            tc.verifyEqual(cells(2, :), {'45', '0', '−0,05', '−1', '1'});
            tc.verifyEqual(cells(4, :), repmat({''}, 1, 5));
            t = page.In.chain;
            t.nominal(1) = 50.1;
            setInput(page, 'chain', t);
            compute(page);
            tc.verifyEqual(page.Out.headline.value, 50.1 - 45 - 4.85, 'AbsTol', 1e-12);

            in = gbd.calc.defaults(S);
            in.stack_template = 'custom';
            P = struct('language', 'tr', 'tools', containers.Map({'calc.stack'}, {struct('inputs', in)}));
            Q = gbd.project.decode(gbd.project.encode(P));
            t = Q.tools('calc.stack').inputs.chain;
            tc.verifyEqual(t{:, :}, in.chain{:, :});
            C = gbd.report.calcSheet(entry, S, in, gbd.calc.stack.compute(in), 'tr');
            row = find(cellfun(@(x) isequal(x, 45), C(:, 3)));
            tc.assertNumElements(row, 1);
            tc.verifyEqual(cell2mat(C(row, 3:6)), [45 0 -0.05 -1]);
        end
    end
end

function ax = newAxes(tc)
% Axes in a hidden figure of their own.
f = figure('Visible', 'off');
tc.addTeardown(@() close(f));
ax = axes(f);
end

function g = pair()
% The first stage of the earlier project: 31/110 teeth, module 2 mm, 15°.
g = struct('z1', 31, 'z2', 110, 'mn', 2, 'alpha_n', 20, 'beta', 15, 'x1', 0, 'x2', 0, 'internal', false, ...
    'Es1', -70, 'Ts1', 30, 'Es2', -90, 'Ts2', 40, 'Aa', 10, 'Fr1', 12, 'Fr2', 14);
end

function T = rowsOf(nominal, upper, lower, coef, dist)
% A chain table of these columns.
n = numel(nominal);
T = table(repmat({'x'}, n, 1), nominal(:), upper(:), lower(:), coef(:), repmat({dist}, n, 1), ...
    'VariableNames', {'name', 'nominal', 'upper', 'lower', 'coef', 'dist'});
end

function v = gearpairInputs(in)
% The gear pair page's inputs of the same pair at the middle tooth thicknesses.
v = gbd.calc.defaults(gbd.calc.gearpair.spec());
for f = {'pair_type', 'z1', 'z2', 'mn_mm', 'alphan_deg', 'beta_deg', 'x1', 'x2'}
    v.(f{1}) = in.(f{1});
end
v.Asn1_mm = (in.Esns1_um - in.Tsn1_um / 2) / 1000;
v.Asn2_mm = (in.Esns2_um - in.Tsn2_um / 2) / 1000;
end
