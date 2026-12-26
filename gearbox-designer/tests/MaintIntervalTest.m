classdef MaintIntervalTest < matlab.unittest.TestCase
    %MAINTINTERVALTEST The maintenance model: the lives of the bearings and their set, the
    %   reliability the user picks, the intervals with their reasons, the events, the duty and
    %   the list of tasks, for every architecture, and the data files behind them.

    properties (Constant)
        BASES = {'computed', 'published', 'input', 'condition', 'none'}
    end

    methods (Test)
        % ---- lives and reliability
        function testPublishedPractice(tc)
            % the 501-D13 gearbox: bearing set L10 9,700 h, opened every 7,000 h on average
            L = gbd.maint.life('set', 9700, 'roller');
            tc.verifyEqual(gbd.maint.life('reliability', L, 7000), 0.92961, 'AbsTol', 5e-6);
            R = gbd.maint.reliability();
            tc.verifyEqual([R.lo R.proposed R.hi], [90 93 99]);
        end

        function testBearingSet(tc)
            L = gbd.maint.life('set', [12000 15000 20000], 'roller');
            tc.verifyEqual(L.L10_h, 5634.4, 'AbsTol', 0.05);
            tc.verifyEqual(L.e, 9 / 8, 'RelTol', 1e-12);
            tc.verifyEqual(gbd.maint.life('period', L, 0.93), 4045.0, 'AbsTol', 0.05);
            tc.verifyEqual(sum([L.items.share]), 1, 'RelTol', 1e-12);
            % three alike bearings are one item of three
            a = gbd.maint.life('set', 12000, 'roller', 3);
            b = gbd.maint.life('set', [12000 12000 12000], 'roller');
            tc.verifyEqual(a.L10_h, b.L10_h, 'RelTol', 1e-12);
            % balls and rollers together: the chances multiply, and the period brings them back
            L = gbd.maint.life('set', [8000 15000], {'ball', 'roller'}, [1 2]);
            R = @(t) 0.9 ^ ((t / 8000) ^ (10 / 9)) * 0.9 ^ (2 * (t / 15000) ^ (9 / 8));
            for t = [500 3000 9000]
                tc.verifyEqual(gbd.maint.life('reliability', L, t), R(t), 'RelTol', 1e-12);
                tc.verifyEqual(gbd.maint.life('period', L, R(t)), t, 'RelTol', 1e-9);
            end
            tc.verifyEqual(R(L.L10_h), 0.9, 'RelTol', 1e-12);
            tc.verifyGreaterThan(L.e, 10 / 9);
            tc.verifyLessThan(L.e, 9 / 8);
        end

        function testReliabilityAtTheRequiredLife(tc)
            L = gbd.maint.life('set', 12000, 'roller');
            tc.verifyEqual(gbd.maint.life('reliability', L, 12000), 0.9, 'RelTol', 1e-12);
            tc.verifyEqual(gbd.maint.life('reliability', L, 0), 1);
            tc.verifyEqual(gbd.maint.life('period', L, 0.9), 12000, 'RelTol', 1e-12);
            tc.verifyEqual(gbd.maint.life('period', L, [0 1 NaN]), [NaN NaN NaN]);
            tc.verifyError(@() gbd.maint.life('age', L), 'gbd:maint:life');
        end

        function testPeriodFallsAsThePercentageRises(tc)
            L = gbd.maint.life('set', 12000, 'roller');
            R = gbd.maint.reliability(L);
            tc.verifyEqual(R.curve.pct, (90:99).');
            tc.verifyTrue(all(diff(R.curve.period_h) < 0));
            tc.verifyEqual(R.curve.period_h(1), 12000, 'RelTol', 1e-12);
            tc.verifyEqual(R.curve.factor([6 10]), [0.52737; 0.12385], 'AbsTol', 5e-6);
            % the maker's factors fall too, but not as fast
            tc.verifyTrue(all(R.a1.a1(2:end) > interp1(R.curve.pct, R.curve.factor, R.a1.reliability_pct(2:end))));
            % the words: what 90 % means, and the numbers of the calculation
            tc.verifySubstring(strjoin(R.text_tr, ' '), 'on rulmandan biri');
            tc.verifySubstring(strjoin(R.text_en, ' '), 'one bearing in ten');
            tc.verifySubstring(strjoin(R.text_tr, ' '), '0,53');
            tc.verifySubstring(strjoin(R.text_en, ' '), '0.12');
        end

        function testLivesOfEveryDesign(tc)
            % the number of bearings in the box; each at least at the life the design asks for
            cases = {'M0', 6, 0; 'M1', 9, 1; 'M2', 3, 2; 'M3', 12, 0; 'M4', 3, 1};
            for c = cases.'
                res = designCase(c{1});
                P = gbd.arch.parts(res);
                L = gbd.maint.life(res);
                tc.verifyEqual(numel(L.items), numel(P.bearings) + c{3}, c{1});
                tc.verifyEqual(L.n, c{2} + sum([P.planetary.N]) - unloaded(L), c{1});
                tc.verifyEqual(L.n_required, L.n - sum([P.planetary.N]), c{1});
                req = res.R.in.L10_req;
                tc.verifyGreaterThanOrEqual([L.items.L10_h], req * (1 - 1e-9), c{1});
                tc.verifyLessThan(L.L10_h, req, c{1});
                tc.verifySubstring(L.note_tr, sprintf('yük taşıyan %d rulman', L.n), c{1});     % not all in the box
                tc.verifySubstring(L.note_en, sprintf('%d bearings that carry load', L.n), c{1});
            end
            for bad = {[], struct('ok', false)}
                L = gbd.maint.life(bad{1});
                tc.verifyEqual({numel(L.items), L.n, L.L10_h}, {0, 0, NaN});
                tc.verifyEqual(gbd.maint.life('period', L, 0.93), NaN);
            end
        end

        function testChosenBearingGivesItsOwnLife(tc)
            % the bearing the calculator picks: the life is that of the calculator
            res = designCase('M1');
            S = gbd.calc.bearing.designSets(res);
            T = gbd.calc.bearing.catalog();
            row = T(T.type == "cyl_roller" & T.d == S(1).values.d_mm, :);
            tc.assumeNotEmpty(row);
            row = row(end, :);
            brg = struct('position', 'pinion_roller', 'designation', char(row.designation), 'd', row.d, ...
                'D', row.D, 'B', row.B, 'catalog_ref', '');
            L = gbd.maint.life(res, brg);
            k = strcmp({L.items.key}, 'inp_roller');
            in = res.R.in;
            t = S(1).values.load_spectrum;
            r = gbd.calc.bearing.life(struct('type', 'cyl_roller', 'C', row.C, 'C0', row.C0, 'Pu', row.Pu, ...
                'f0', row.f0, 'd', row.d, 'D', row.D, 'n_lim', row.n_lim), struct('spectrum', ...
                [t.share_pct / 100, t.Fr_N, t.Fa_N], 'n', S(1).values.n_rpm, 'Fr0', 1, 'Fa0', 0, 'kos', 1, ...
                'L10req', in.L10_req, 's0min', 1, 'a1', 1, 'ec', 0.5, 'nu', 20));
            tc.verifyEqual(L.items(k).L10_h, r.L10h, 'RelTol', 1e-9);
            tc.verifyEqual({L.items(k).basis, L.items(k).designation}, {'selected', char(row.designation)});
            tc.verifyEqual(L.n_required, gbd.maint.life(res).n_required - 2);
            tc.verifySubstring(L.note_tr, sprintf('%d rulman daha seçilmedi', L.n_required));
            tc.verifySubstring(gbd.maint.life(res).note_tr, 'hiçbiri daha seçilmedi');
            % a name the catalogue does not have changes nothing
            brg.designation = 'X 1';
            tc.verifyEqual(gbd.maint.life(res, brg).L10_h, gbd.maint.life(res).L10_h);
        end

        function testPlainBearingHasNoFatigueLife(tc)
            for code = {'M2', 'M4'}
                res = plainCase(code{1});
                L = gbd.maint.life(res);
                k = strcmp({L.items.kind}, 'plain');
                tc.verifyEqual(sum(k), numel(gbd.arch.parts(res).planetary), code{1});
                tc.verifyEqual([L.items(k).L10_h], NaN(1, sum(k)));
                tc.verifyEqual([L.items(k).share], zeros(1, sum(k)));
                tc.verifyTrue(isfinite(L.L10_h), 'the other bearings give the life of the box');
                T = gbd.maint.tasks(res);
                tc.verifyTrue(any(strcmp({T.id}, 'planet_plain')));
                tc.verifyFalse(any(strcmp({T.id}, 'planet_rollers')));
            end
        end

        % ---- intervals
        function testNoIntervalWithoutItsReason(tc)
            for code = {'M0', 'M1', 'M2', 'M3', 'M4'}
                T = gbd.maint.tasks(designCase(code{1}));
                for t = T
                    i = t.interval;
                    what = [code{1} ' ' t.id];
                    tc.verifyTrue(ismember(i.basis, tc.BASES), what);
                    tc.verifyNotEmpty(i.reason_tr, what);
                    tc.verifyNotEmpty(i.reason_en, what);
                    if ismember(i.basis, {'computed', 'published', 'input'})
                        tc.verifyGreaterThan(i.value, 0, what);
                        tc.verifyEqual(i.unit, 'h', what);
                        tc.verifyNotEmpty(i.source_tr, what);
                        tc.verifyNotEmpty(i.source_en, what);
                    else
                        tc.verifyEqual({i.value, i.unit}, {NaN, ''}, what);
                    end
                end
            end
            % a task without a rule of its own names who gives the interval
            i = gbd.maint.interval('oil_change', struct());
            tc.verifyEqual({i.value, i.basis}, {NaN, 'none'});
            tc.verifySubstring(i.reason_tr, 'üreticisi ya da');
            tc.verifySubstring(i.reason_en, 'maker');
            tc.verifyError(@() gbd.maint.interval('no_such_task', struct()), 'gbd:maint:task');
        end

        function testOverhaulFollowsThePercentage(tc)
            L = gbd.maint.life('set', [12000 15000 20000], 'roller');
            at = @(pct) gbd.maint.interval('overhaul', struct('life', L, 'reliability_pct', pct));
            i = at(93);
            tc.verifyEqual({i.value, i.unit, i.basis}, {4040, 'h', 'computed'});
            tc.verifySubstring(i.reason_tr, '%93');
            tc.verifyEqual(gbd.maint.interval('overhaul', struct('life', L)).value, 4040, 'the proposed percentage');
            tc.verifyEqual(at(90).value, 5630);
            tc.verifyLessThan(at(99).value, 700);
            for pct = [89.9 99.1 NaN]
                i = at(pct);
                tc.verifyEqual({i.value, i.basis}, {NaN, 'none'});
                tc.verifySubstring(i.reason_tr, '90');
                tc.verifySubstring(i.reason_en, '99');
            end
            i = gbd.maint.interval('overhaul', struct());
            tc.verifyEqual({i.value, i.basis}, {NaN, 'none'});
        end

        function testUnusableReliabilityOrLifeIsNoCrash(tc)
            % a field left empty on a page: the proposed percentage, and no period without lives
            L = gbd.maint.life('set', [12000 15000 20000], 'roller');
            i = gbd.maint.interval('overhaul', struct('life', L, 'reliability_pct', []));
            tc.verifyEqual({i.value, i.basis}, {4040, 'computed'});
            tc.verifySubstring(i.reason_tr, '%93');
            for bad = {[91 93], '93', true, 1i}
                i = gbd.maint.interval('overhaul', struct('life', L, 'reliability_pct', bad{1}));
                tc.verifyEqual({i.value, i.basis}, {NaN, 'none'});
                tc.verifySubstring(i.reason_en, '99');
            end
            for none = {[], NaN, struct()}
                for id = {'overhaul', 'bearings'}
                    i = gbd.maint.interval(id{1}, struct('life', none{1}));
                    tc.verifyEqual({i.value, i.basis}, {NaN, 'none'});
                    tc.verifySubstring(i.reason_en, 'lives of the bearings are not known');
                end
                i = gbd.maint.interval('overhaul', struct('life', none{1}, 'own', struct('overhaul', 2000)));
                tc.verifyEqual({i.value, i.basis}, {2000, 'input'});
                tc.verifyEqual(i.reason_en, gbd.ui.str('maint_own', 'en'));
            end
            % the list of a design works its lives out when they are left empty
            res = designCase('M1');
            T = gbd.maint.tasks(res, struct('life', [], 'reliability_pct', []));
            tc.verifyEqual(T(strcmp({T.id}, 'overhaul')).interval.value, ...
                gbd.maint.interval('overhaul', struct('life', gbd.maint.life(res))).value);
        end

        function testShortPeriodsAreRoundedDownToo(tc)
            % the period of one bearing at 90 % is its life
            at = @(t) gbd.maint.interval('overhaul', struct('life', gbd.maint.life('set', t, 'roller'), ...
                'reliability_pct', 90)).value;
            cases = [1234.5 1230; 57.68 50; 10 10; 10 - 1e-13 10; 9.96 9; 7.123 7; 1 1; 0.768 0.7];
            for c = cases.'
                tc.verifyEqual(at(c(1)), c(2), 'AbsTol', 1e-9, sprintf('%g h', c(1)));
            end
            % the hand case of an independent reader: 576.8 h at 95 %
            L = gbd.maint.life('set', [10000 8000 5000], {'roller', 'ball', 'roller'}, [2 1 4]);
            tc.verifyEqual(L.L10_h, 1094.6, 'AbsTol', 0.05);
            tc.verifyEqual(gbd.maint.life('period', L, 0.95), 576.8, 'AbsTol', 0.05);
            i = gbd.maint.interval('overhaul', struct('life', L, 'reliability_pct', 95));
            tc.verifyEqual(i.value, 570);
        end

        function testBearingThatIsNotThereDoesNotCount(tc)
            L = gbd.maint.life('set', [12000 100], 'roller', [1 0]);
            tc.verifyEqual({L.L10_h, L.n}, {12000, 1}, 'RelTol', 1e-12);
            tc.verifyEqual([L.items.share], [1 0], 'AbsTol', 1e-12);
            L = gbd.maint.life('set', 12000, 'roller', 0);
            tc.verifyEqual({L.L10_h, L.n}, {NaN, 0});
            tc.verifyEqual(gbd.maint.life('reliability', L, 100), NaN);
        end

        function testNoteNamesEverySourceOfTheLives(tc)
            % the life asked for stands for the main bearings only; planet rollers have their own
            word = {'Planet makaralarının ömrü', 'life of the planet rollers'};
            for c = {'M1', true; 'M0', false; 'M3', false}.'
                L = gbd.maint.life(designCase(c{1}));
                tc.verifySubstring(L.note_tr, 'Ana rulmanların hiçbiri', c{1});
                tc.verifyEqual([contains(L.note_tr, word{1}), contains(L.note_en, word{2})], [c{2} c{2}], c{1});
            end
            L = gbd.maint.life(plainCase('M2'));
            tc.verifyFalse(contains(L.note_tr, word{1}), 'plain planet bearings have no such life');
        end

        function testOwnIntervalWinsAndTellsItsChance(tc)
            L = gbd.maint.life('set', [12000 15000 20000], 'roller');
            i = gbd.maint.interval('oil_change', struct('own', struct('oil_change', 250)));
            tc.verifyEqual({i.value, i.unit, i.basis}, {250, 'h', 'input'});
            i = gbd.maint.interval('bearings', struct('life', L, 'own', struct('overhaul', 5634)));
            tc.verifyEqual({i.value, i.basis}, {5634, 'input'}, 'the shop jobs follow the overhaul');
            tc.verifySubstring(i.reason_tr, '5.634');
            i = gbd.maint.interval('overhaul', struct('life', L, 'own', struct('overhaul', 5634)));
            tc.verifySubstring(i.reason_tr, ' 90 tanesi');
            i = gbd.maint.interval('gears', struct('life', L, 'own', struct('overhaul', 5634, 'gears', 3000)));
            tc.verifyEqual(i.value, 3000, 'an interval of its own goes first');
            i = gbd.maint.interval('overhaul', struct('life', L, 'own', struct('overhaul', 12000)));
            low = strtrim(gbd.ui.str('maint_own_low', 'tr'));
            tc.verifySubstring(i.reason_tr, low(1:12));
            for bad = {0, -5, NaN, Inf, 'x'}
                i = gbd.maint.interval('oil_change', struct('own', struct('oil_change', bad{1})));
                tc.verifyEqual({i.value, i.basis}, {NaN, 'none'});
            end
        end

        function testAnotherEnginesIntervalIsOnlyAnExample(tc)
            P = gbd.maint.data('published');
            other = P(P.applies == "other", :);
            for id = unique(other.task).'
                T = gbd.maint.data('tasks');
                if ~any(T.id == id)
                    continue
                end
                i = gbd.maint.interval(char(id), struct());
                tc.verifyNotEqual(i.basis, 'published', char(id));
                tc.verifyTrue(isnan(i.value), char(id));
                tc.verifyEqual(sort({i.examples.id}), sort(cellstr(P.id(P.task == id)).'), char(id));
            end
            % a practice that names no engine is an interval of its own
            i = gbd.maint.interval('oil_type_filter', struct());
            tc.verifyEqual({i.value, i.value_hi, i.unit, i.basis}, {5, 15, 'h', 'published'});
            tc.verifyNotEmpty(i.source_url);
        end

        % ---- events
        function testOvertorqueZonesOfTheStudy(tc)
            for code = {'M1', 'M0', 'M2', 'M3', 'M4'}
                res = designCase(code{1});
                e = eventOf(gbd.maint.events(res), 'overtorque');
                tc.verifyEqual(e.state, 'evaluated', code{1});
                z = e.zones;
                tc.verifyEqual(numel(z), 3, code{1});
                tc.verifyEqual([z.lo], [100, z(1).hi, z(2).hi], code{1});
                tc.verifyTrue(all(diff([z.lo z(3).hi]) > 0), code{1});
                tc.verifyEqual(z(1).hi, 100 * res.R.in.K_over, 'RelTol', 1e-12, code{1});
                tc.verifyEqual(z(2).lo_abs, res.R.in.K_over * res.R.in.T_PT, 'RelTol', 1e-12, code{1});
                % at the static limit the weakest part has the safety 1, no part less
                s = staticSafeties(gbd.arch.parts(res), z(3).lo / 100);
                tc.verifyEqual(min(s), 1, 'AbsTol', 1e-9, code{1});
                tc.verifyEqual(100 * e.parts(1).ratio, z(3).lo, 'RelTol', 1e-12, code{1});
                tc.verifyTrue(issorted([e.parts.ratio]), code{1});
                tc.verifySubstring(z(3).why_tr, e.parts(1).label_tr, code{1});
                tc.verifySubstring(z(3).why_en, e.parts(1).label_en, code{1});
            end
        end

        function testOverspeedZones(tc)
            res = designCase('M1');
            P = gbd.arch.parts(res);
            e = eventOf(gbd.maint.events(res), 'overspeed');
            z = e.zones;
            tc.verifyEqual(z(1).hi, 100 * res.R.in.overspeed, 'RelTol', 1e-12);
            n = arrayfun(@(s) s.ref.n_cr / s.n, P.shafts);
            tc.verifyEqual(z(3).lo, 100 * max(min(n), res.R.in.overspeed), 'RelTol', 1e-12);
            tc.verifyEqual(z(3).lo_abs, z(3).lo / 100 * res.R.in.n_PT, 'RelTol', 1e-12);
            tc.verifyEqual({z(1).abs_unit, z(1).unit}, {'rpm', '%'});
        end

        function testSuddenStopNeedsTheTorsionTool(tc)
            res = designCase('M1');
            e = eventOf(gbd.maint.events(res), 'sudden_stop');
            tc.verifyEqual({e.state, e.value, e.limit}, {'not_evaluated', NaN, NaN});
            tc.verifySubstring(e.reason_tr, 'urulma');
            tc.verifyNotEmpty(e.zones(1).do_tr, 'the box is opened all the same');
            % with the tool's result: below and above the torque at which the shaft yields
            for c = {9000, false; 16000, true}.'
                e = eventOf(gbd.maint.events(res, torsionResult(c{1}, 12000, 'pass', '')), 'sudden_stop');
                tc.verifyEqual({e.state, e.value, e.limit}, {'evaluated', c{1}, 12000});
                replace = strtrim(gbd.ui.str('maint_do_stop_replace', 'en'));
                tc.verifyEqual(contains(e.zones(1).do_en, replace), c{2});
            end
            % a tool that ran without its inputs says what it lacks
            e = eventOf(gbd.maint.events(res, torsionResult(NaN, NaN, 'not_evaluated', 'the inertia is missing')), 'sudden_stop');
            tc.verifyEqual(e.state, 'not_evaluated');
            tc.verifySubstring(e.reason_en, 'the inertia is missing');
        end

        function testEveryEventSaysWhatToDoAndWhy(tc)
            for res = {designCase('M1'), plainCase('M2'), designCase('M3')}
                E = gbd.maint.events(res{1});
                tc.verifyEqual({E.id}, {'overtorque', 'overspeed', 'sudden_stop', 'prop_strike', 'oil_pressure', 'metal_found'});
                for e = E
                    tc.verifyTrue(ismember(e.state, {'evaluated', 'not_evaluated', 'always'}), e.id);
                    tc.verifyEqual(isempty(e.reason_tr), strcmp(e.state, 'evaluated'), e.id);
                    tc.verifyNotEmpty(e.source_tr, e.id);
                    for z = e.zones
                        tc.verifyNotEmpty(z.do_tr, e.id);
                        tc.verifyNotEmpty(z.do_en, e.id);
                        tc.verifyNotEmpty(z.why_tr, e.id);
                        tc.verifyNotEmpty(z.why_en, e.id);
                    end
                end
            end
            tc.verifyEmpty(gbd.maint.events([]));
            % plain planet bearings are looked at after a loss of oil
            word = 'kaymalı yata';
            plain = eventOf(gbd.maint.events(plainCase('M2')), 'oil_pressure');
            roller = eventOf(gbd.maint.events(designCase('M2')), 'oil_pressure');
            tc.verifySubstring(plain.zones.do_tr, word);
            tc.verifyFalse(contains(roller.zones.do_tr, word));
        end

        % ---- the duty and the list
        function testDutyOfTheLives(tc)
            res = designCase('M1');
            M = gbd.maint.mission(res);
            in = res.R.in;
            tc.verifyEqual(M.duty.share_pct, 100 * in.mission(:, 1), 'RelTol', 1e-12);
            tc.verifyEqual(sum(M.duty.share_pct), 100, 'RelTol', 1e-12);
            % the constant torque that gives a roller bearing the same life
            tc.verifyEqual(M.equal_pct, 100 * sum(in.mission(:, 1) .* in.mission(:, 2) .^ (10 / 3)) ^ 0.3, 'RelTol', 1e-12);
            tc.verifyEqual(M.L10_req_h, in.L10_req);
            tc.verifyNotEmpty(M.note_tr);
            tc.verifyEqual(M.basis, 'given');
            % an engine with a duty of its own is not said to fly another engine's; one whose
            % duty is not known is rated at its largest continuous torque, and that is said
            tc.verifyFalse(contains(M.note_en, 'T700'));
            res.params.engine_id = 't56_a1';
            tc.verifyEqual(gbd.maint.mission(res), M);
            res.params.mission_mode = 'continuous';
            C = gbd.maint.mission(res);
            tc.verifyEqual(C.basis, 'continuous');
            tc.verifySubstring(C.note_en, 'are not known');
            tc.verifyFalse(contains(C.note_en, 'T700'));
            M = gbd.maint.mission([]);
            tc.verifyEqual({height(M.duty), M.equal_pct}, {0, NaN});
        end

        function testListOfEveryDesign(tc)
            for code = {'M0', 'M1', 'M2', 'M3', 'M4'}
                res = designCase(code{1});
                P = gbd.arch.parts(res);
                [T, left] = gbd.maint.tasks(res);
                tc.verifyEqual(numel(unique({T.id})), numel(T), code{1});
                tc.verifyTrue(all(strcmp({T.box}, 'rgb')), code{1});
                % every bearing, gear and shaft of the design is in the job of its kind
                L = gbd.maint.life(res);
                keys = @(id) sort({T(strcmp({T.id}, id)).parts.key});
                planets = endsWith({L.items.key}, '_planets');
                tc.verifyEqual(keys('bearings'), sort({L.items(~planets).key}), code{1});
                tc.verifyEqual(keys('shafts'), sort({P.shafts.key}), code{1});
                gears = 2 * sum(cellfun(@isempty, {P.meshes.tag})) + 3 * numel(P.planetary);
                tc.verifyEqual(numel(keys('gears')), gears, code{1});
                has = @(id) any(strcmp({T.id}, id));
                tc.verifyEqual([has('carrier'), has('sun_planets'), has('planet_rollers')], ...
                    repmat(~isempty(P.planetary), 1, 3), code{1});
                tc.verifyEqual({left.id}, {'agb_pump', 'agb_pump_drive'}, code{1});
                tc.verifyNotEmpty(left(1).reason_tr);
                % with an accessory gearbox its jobs come in
                T = gbd.maint.tasks(res, struct('boxes', {{'rgb', 'agb'}}));
                tc.verifyTrue(any(strcmp({T.id}, 'agb_pump')), code{1});
            end
            [T, left] = gbd.maint.tasks([]);
            tc.verifyEqual([numel(T), numel(left)], [0 0]);
        end

        function testTimesAreEstimatesFromTheirParts(tc)
            T = gbd.maint.tasks(designCase('M1'));
            t = T(strcmp({T.id}, 'oil_change'));
            % 30 + 20 + 2 (1 + 3) + 15 + 30
            tc.verifyEqual(t.minutes, 103);
            tc.verifyEqual(T(strcmp({T.id}, 'overhaul')).minutes, NaN);
            tc.verifyEqual({t.tools.id}, {'hand_tools', 'drain_pan'});
        end

        % ---- texts and data
        function testTextsReadInBothLanguages(tc)
            for res = {designCase('M1'), plainCase('M2'), designCase('M3')}
                shown = [textsOf(gbd.maint.tasks(res{1})); textsOf(gbd.maint.events(res{1})); ...
                    textsOf(gbd.maint.life(res{1})); textsOf(gbd.maint.mission(res{1})); ...
                    textsOf(rmfield(gbd.maint.reliability(gbd.maint.life(res{1})), {'rows', 'curve', 'a1'}))];
                tc.verifyGreaterThan(size(shown, 1), 100);
                for k = 1:size(shown, 1)
                    [lang, t] = shown{k, :};
                    tc.verifyEmpty(notationLeaks(t), t);
                    tc.verifyEmpty(rawIds(t, lang), t);
                    tc.verifyFalse(contains(t, {'%s', '%%', '  ', 'NaN'}), t);
                    if strcmp(lang, 'en')
                        tc.verifyEmpty(regexp(t, '[ığşİĞŞ]', 'once'), t);
                    end
                end
            end
        end

        function testDataFiles(tc)
            for name = {'tasks', 'published', 'tools', 'times', 'reliability', 'torques', 'storage', 'symptoms'}
                T = gbd.maint.data(name{1});
                tc.verifyGreaterThan(height(T), 0, name{1});
                for c = T.Properties.VariableNames(endsWith(T.Properties.VariableNames, '_tr'))
                    tc.verifyEqual(T.(c{1}) == "", T.(strrep(c{1}, '_tr', '_en')) == "", [name{1} ' ' c{1}]);
                end
                tc.verifyTrue(all(T.source_url ~= "" | gbd.lib.ownChoice(T.source_tr, T.source_en)), name{1});
            end
            % every published row belongs to a task or an event
            P = gbd.maint.data('published');
            E = gbd.maint.events(designCase('M1'));
            tc.verifyEmpty(setdiff(cellstr(P.task), [cellstr(gbd.maint.data('tasks').id); {E.id}.']));
            tc.verifyTrue(all(P.source_url ~= ""), 'a published number has its document');
            tc.verifyError(@() gbd.maint.data('no_such_table'), 'gbd:maint:data');
        end

        function testBrokenRowNamesItsPlace(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            own = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'maintenance');
            A = readlines(fullfile(own, 'times.csv'), 'EmptyLineRule', 'skip');
            cases = {strrep(A(3), ';0.5;', ';half;'), 'remove_min'; regexprep(A(3), ';;$', ';http://www.nasa.gov;2026-12-22'), 'source_url'; ...
                replace(A(3), {'Uygulamanın varsayımı: ', 'Assumption of the app: '}, ''), 'source_url'; ...
                A(2), 'id'; strrep(A(3), 'One bolt or nut', ''), 'name_en'};
            for c = cases.'
                file = fullfile(folder, 'times.csv');
                writelines([A(1:2); c{1}], file);
                try
                    gbd.maint.data('times', folder);
                    tc.verifyFail(c{2});
                catch err
                    tc.verifyEqual(err.identifier, 'gbd:maint:data', c{2});
                    tc.verifySubstring(err.message, 'row 3');
                    tc.verifySubstring(err.message, c{2});
                end
                delete(file);
            end
        end
    end
end

% ---------------------------------------------------------------- helpers

function n = unloaded(L)
% The number of bearings no load reaches.
n = sum([L.items(strcmp({L.items.basis}, 'unloaded')).count]);
end

function e = eventOf(E, id)
e = E(strcmp({E.id}, id));
assert(isscalar(e), 'eventOf: no single event %s', id);
end

function s = staticSafeties(P, K)
% The static safeties of every tooth and shaft at K times the rated torque, by the
% functions of the design.
s = [];
for m = P.meshes
    r = iso6336_lite(m.ref.g, K * m.T1, m.n1, m.f_st);
    s = [s, r.S_H1, r.S_H2, r.S_F1, r.S_F2]; %#ok<AGROW>
end
for x = P.shafts
    k = K / x.in.K_over;
    c = shaft_check(x.d_o, x.d_i, x.T, x.M_alt, x.F_a, k * x.T_lim, k * x.M_lim, k * x.F_a_lim, x.in);
    s = [s, c.n_yield]; %#ok<AGROW>
end
end

function out = torsionResult(value, limit, state, reason)
% What the torsion tool gives of the sudden stop.
out.checks = struct('id', {'resonance', 'stop_torque'}, 'value', {1, value}, 'limit', {1, limit}, ...
    'state', {'pass', state}, 'reason_tr', {'', reason}, 'reason_en', {'', reason});
end

function L = textsOf(x)
% Every text of a structure with the language of its field: rows {language, text}.
L = cell(0, 2);
if isstruct(x)
    for k = 1:numel(x)
        for f = reshape(fieldnames(x), 1, [])
            v = x(k).(f{1});
            lang = regexp(f{1}, '(tr|en)$', 'match', 'once');
            if isstruct(v)
                L = [L; textsOf(v)]; %#ok<AGROW>
            elseif endsWith(f{1}, {'_tr', '_en'}) && ~startsWith(f{1}, 'source')
                for t = reshape(cellstr(v), 1, [])
                    if ~isempty(t{1})
                        L(end + 1, :) = {lang, t{1}}; %#ok<AGROW>
                    end
                end
            end
        end
    end
end
end
