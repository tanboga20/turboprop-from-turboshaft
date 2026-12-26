classdef AuditRunTest < matlab.unittest.TestCase
%AUDITRUNTEST One design through every criterion (gbd.audit.run): a row for each, its number
%   that of the page behind it, and nothing passes that was not judged: an error, a missing
%   input, a mesh that did not converge, a value taken over from another design, a limit the
%   company did not give. The library engines through the fast check, the T700 through the
%   detailed one, and the time a candidate takes.

    methods (Test)
        function testEveryCriterionHasARow(tc)
            A = study();
            k = gbd.audit.criteria();
            tc.verifyEqual({A.rows.id}, {k.id});
            wholeRows(tc, A);
            tc.verifyTrue(A.complete);
            tc.verifyEqual(sum(cell2mat(struct2cell(A.counts))), numel(k));
            tc.verifyEmpty(A.unused, strjoin(A.unused, ', '));
            % what the fast check leaves for the detailed one says so, and what the app cannot do
            % three of them have the temperatures the design was sized with: the worst bearing counts,
            % one that fails in the worst case only is left open, and a ring that comes loose with
            % the middle coefficients too is a finding: the condition is not met
            warm = ismember({k.id}, {'bearing_clearance', 'bearing_heat', 'inner_rings_hot'});
            R = gbd.size.withRunning(cachedRun(studyRegistry())).R.sized.running;
            left = min(cellfun(@(S, taken) S(2) - taken, {R.S}, {R.needed}));
            [hold, j] = min(cellfun(@(h) h(end), {R.hold}), [], 'omitnan');
            loose = hold <= 0 && R(j).mid <= 0;
            if loose, hold = R(j).mid; end
            hot = cellfun(@(T) T(2), {R.hot});
            top = cellfun(@gbd.calc.bearing.steelLimit, {R.steel});
            [use, j] = max(hot ./ top);
            words = {'fail', 'not_evaluated', 'pass'};
            for x = {'bearing_clearance', left, 1 + (left > 0); 'inner_rings_hot', hold, 1 + (hold > 0) - loose; ...
                    'bearing_heat', hot(j), 1 + (use <= 1)}'
                r = A.rows(strcmp({A.rows.id}, x{1}));
                tc.verifyEqual({r.state, r.tool}, {words{1 + x{3}}, 'calc.thermal'}, r.id);
                tc.verifyEqual(r.value, x{2}, 'AbsTol', 1e-9, r.id);
            end
            for j = find(strcmp({k.tier}, 'final') & ~warm)
                tc.verifyTrue(any(strcmp(A.rows(j).cause, {'later', 'data', 'part'})), k(j).id);
                tc.verifyNotEqual(A.rows(j).state, 'pass', k(j).id);
            end
            none = strcmp({k.tier}, 'none');
            tc.verifyTrue(all(strcmp({A.rows(none).cause}, 'none')));
            tc.verifyEqual({A.rows(none).reason_tr}, {k(none).why_tr});
            tc.verifyEqual(A.ok, ~any(strcmp({A.rows.state}, 'fail') & [A.rows.blocking]));
        end

        function testSameNumbersAsThePages(tc)
            % every row that was judged: the value and the limit are those of a check its page
            % gives for the design, and no check of the criterion there is closer to its limit;
            % the pages show the design with the oil and the bearings its temperatures ask for
            res = gbd.size.withRunning(cachedRun(studyRegistry()));
            A = study();
            k = gbd.audit.criteria();
            n = 0;
            for r = A.rows(ismember({A.rows.state}, {'pass', 'fail'}))
                e = entryAt(r.tool);
                from = k(strcmp({k.id}, r.id)).from;
                if isempty(e) || isempty(e.compute) || strcmp(e.id, 'production.heat') || any(startsWith(from, 'design.audit'))
                    continue
                end
                ids = extractAfter(from(startsWith(from, [r.tool ':'])), ':');
                c = pageChecks(res, e);
                c = c(ismember({c.id}, ids));
                if strcmp(e.id, 'calc.thermal')         % the sizing takes another cruise than the page
                    open = any(strcmp({c.state}, 'finding'));       % one bearing is enough
                    tc.verifyEqual([any(strcmp({c.state}, 'pass')) && ~open, open], strcmp({'pass', 'fail'}, r.state), r.id);
                    continue
                end
                hit = cellfun(@(v, l) same(v, r.value) && same(l, r.limit), {c.value}, {c.limit});
                tc.verifyTrue(any(hit), sprintf('%s: %g against %g', r.id, r.value, r.limit));
                if isfinite(r.margin) && isscalar(unique(extractBefore(from, ':')))
                    m = arrayfun(@reserve, c);
                    if strcmp(r.id, 'splines')          % the better of a key and a spline
                        continue
                    end
                    tc.verifyEqual(r.margin, min(m), 'AbsTol', 1e-12, r.id);
                end
                n = n + 1;
            end
            tc.verifyGreaterThan(n, 12);
            row = @(id) A.rows(strcmp({A.rows.id}, id));
            % the numbers of the search itself, and the period of the maintenance plan
            L = res.R.best;
            tc.verifyEqual(row('pitting').value, min([L.s1.r.S_H, L.s2.r_sp.S_H, L.s2.r_pr.S_H]), 'RelTol', 1e-9);
            brg = gbd.maint.bearings(res);
            o = gbd.maint.interval('overhaul', struct('brg', brg, 'life', gbd.maint.life(res, brg)));
            tc.verifyEqual(row('overhaul').value, o.value);
        end

        function testErrorIsNotAPass(tc)
            % a calculation that stops: its criteria are not evaluated and give its error, also
            % where another calculation passed; the rest stays as it was
            S = gbd.audit.sources();
            S(strcmp({S.id}, 'calc.planetary')).run = @broken;
            A = gbd.audit.run(cachedRun(studyRegistry()), struct('Sources', S, 'only', ...
                {{'pitting', 'planet_assembly', 'shaft_yield'}}));
            for id = {'pitting', 'planet_assembly'}
                r = A.rows(strcmp({A.rows.id}, id{1}));
                tc.verifyEqual({r.state, r.cause}, {'not_evaluated', 'error'}, id{1});
                tc.verifySubstring(r.reason_en, 'the planets broke');
                tc.verifySubstring(r.reason_tr, 'Planet kademesi');
            end
            tc.verifyEqual(A.rows(strcmp({A.rows.id}, 'shaft_yield')).state, 'pass');
            tc.verifyEqual({A.used(strcmp({A.used.id}, 'calc.planetary')).state}, {'error'});
            tc.verifyFalse(A.complete);                     % only three criteria
        end

        function testAHousingThatIsNotSizedSaysSo(tc)
            % A housing whose walls are those from before its sizing: what it does not hold names the page that
            % sizes it, beside the numbers. What holds, and a housing that is sized, stay as they are.
            S = gbd.audit.sources();
            at = strcmp({S.id}, 'advanced.housingfea');
            S(at).run = @(C) weakHousing(C);
            S(at).there = true;
            res = cachedRun(studyRegistry());
            if isfield(res, 'detail')
                res = rmfield(res, 'detail');
            end
            opt = struct('tier', 'final', 'Sources', S, 'heat', false, 'only', {{'housing_fatigue', 'housing_yield'}});
            for sized = [false true]
                if sized
                    res = gbd.calc.housingfea.withWalls(res, 8 * ones(1, 9));
                end
                r = gbd.audit.run(res, opt).rows;
                weak = r(strcmp({r.id}, 'housing_fatigue'));
                tc.verifyEqual({weak.state, weak.value}, {'fail', 0.55});
                tc.verifyEqual(contains({weak.reason_tr, weak.reason_en}, {'daha boyutlandırılmadı', 'not sized yet'}), [~sized ~sized]);
                tc.verifyEqual(contains(weak.reason_en, 'Housing and planets'), ~sized);
                tc.verifySubstring(weak.reason_en, 'why it is weak');
                holds = r(strcmp({r.id}, 'housing_yield'));
                tc.verifyEqual(holds.state, 'pass');
                tc.verifyFalse(contains(holds.reason_en, 'not sized yet'));
            end
        end

        function testAPlaceWithoutOilDropsTheDesign(tc)
            % teeth or a bearing without a single oil jet: the row fails and the design with it
            k = gbd.audit.criteria();
            k = k(strcmp({k.id}, 'oil_everywhere'));
            tc.assertNumElements(k, 1);
            tc.verifyTrue(k.blocking);
            S = gbd.audit.sources();
            S = S(strcmp({S.id}, 'cad.parts'));
            tools = struct('id', 'cad.parts', 'title_tr', 'p', 'title_en', 'p', 'state', 'ran', 'reason_tr', '', 'reason_en', '');
            for empty = [true false]
                f = gbd.cad.oil.finding('no_oil', {'a', 'b'}, 2, 1);
                P = struct('findings', f(empty), 'parts', []);
                x = S.run(struct('res', struct(), 'tier', 'fast', 'bearings', [], 'more', struct('plan', P), 'failed', struct()));
                if ~empty                                  % only a plan with its oil system can find it
                    x = gbd.audit.result('cad.parts', struct('k', 1, 'label_tr', 'p', 'label_en', 'p'), '', ...
                        gbd.calc.check('no_oil', {'a', 'a'}, 'pass', 0, 0, '–', {'', ''}));
                end
                r = gbd.audit.evaluate(k, struct('tier', 'final', 'checks', x, 'tools', tools));
                state = {'pass', 'fail'};
                tc.verifyEqual(r.state, state{1 + empty});
            end
        end

        function testAMissingClampIsNotCertainAndADryJetFails(tc)
            % an outer oil tube without a place for a clamp is a matter of the detail drawing: the
            % row of the oil system is then not certain and says what to do; a dry jet fails it
            k = gbd.audit.criteria();
            k = k(strcmp({k.id}, 'oil_passages'));
            S = gbd.audit.sources();
            S = S(strcmp({S.id}, 'cad.parts'));
            clamp = gbd.cad.oil.finding('tube_clamp', {'a', 'a'}, 459, 186);
            dry = clamp;
            [dry.code, dry.msg_tr, dry.msg_en] = deal('dry', 'kuru', 'no oil');
            tools = struct('id', 'cad.parts', 'title_tr', 'p', 'title_en', 'p', 'state', 'ran', 'reason_tr', '', 'reason_en', '');
            cases = {clamp, 'not_evaluated', 'data'; [clamp, dry], 'fail', ''; clamp([]), 'pass', ''};
            for c = cases.'
                P = struct('findings', c{1}, 'parts', []);
                x = S.run(struct('res', struct(), 'tier', 'fast', 'bearings', [], 'more', struct('plan', P), 'failed', struct()));
                % what only a plan with its oil system can find is as it should be
                for code = setdiff(extractAfter(k.from, ':'), {x.id})
                    x = [x, gbd.audit.result('cad.parts', struct('k', 1, 'label_tr', 'p', 'label_en', 'p'), '', ...
                        gbd.calc.check(code{1}, {'a', 'a'}, 'pass', 0, 0, '–', {'', ''}))]; %#ok<AGROW>
                end
                r = gbd.audit.evaluate(k, struct('tier', 'final', 'checks', x, 'tools', tools));
                tc.verifyEqual({r.state, r.cause}, c(2:3).');
                if strcmp(c{3}, 'data')
                    tc.verifyEqual(r.value, 1);                     % the page then says: the result is not certain
                    tc.verifySubstring(r.reason_en, 'Fix it there to a flange bolt');
                    tc.verifySubstring(r.reason_tr, 'flanş cıvatasına');
                end
            end
        end

        function testMissingDataIsNotAPass(tc)
            k = criterion({'calc.a:x', 'calc.b:y'}, {'calc.a:sure'});
            ok = @(tool, id) check(tool, id, 1, 'pass', 2, 1);
            all = [ok('calc.a', 'x'), ok('calc.a', 'sure'), ok('calc.b', 'y')];
            tools = [tool('calc.a', 'ran'), tool('calc.b', 'ran')];
            judge = @(checks, tools) gbd.audit.evaluate(k, struct('tier', 'final', 'checks', checks, 'tools', tools));
            r = judge(all, tools);
            tc.verifyEqual({r.state, r.value, r.margin, r.judged}, {'pass', 2, 1, 2});
            % a check that could not be judged
            open = all;
            open(3) = check('calc.b', 'y', 1, 'not_evaluated', NaN, NaN);
            r = judge(open, tools);
            tc.verifyEqual({r.state, r.cause, r.reason_en}, {'not_evaluated', 'data', 'why not'});
            % the check on the calculation itself did not pass, or is not there
            unsure = all;
            unsure(2) = check('calc.a', 'sure', 1, 'finding', 9, 8);
            r = judge(unsure, tools);
            tc.verifyEqual({r.state, r.cause}, {'not_evaluated', 'data'});
            r = judge(all([1 3]), tools);
            tc.verifyEqual({r.state, r.cause}, {'not_evaluated', 'data'});
            % one of its checks its calculation should give and did not
            k.from{end + 1} = 'calc.a:z';
            r = gbd.audit.evaluate(k, struct('tier', 'final', 'checks', all, 'tools', tools));
            tc.verifyEqual({r.state, r.cause}, {'not_evaluated', 'data'});
            k.optional = {'calc.a:z'};
            r = gbd.audit.evaluate(k, struct('tier', 'final', 'checks', all, 'tools', tools));
            tc.verifyEqual(r.state, 'pass', 'an optional one may be missing');
            % a calculation that is not there, was stopped, or gave no check
            for state = {'absent', 'stopped', 'error'}
                r = judge(all(1:2), [tools(1), tool('calc.b', state{1})]);
                tc.verifyEqual({r.state, r.cause}, {'not_evaluated', state{1}});
            end
            % a check that only the worst estimate fails: its value without a verdict
            c = gbd.calc.check('x', {'ad', 'name'}, 'finding', 120, 100, '%', {'kesin değil', 'not certain'});
            set = struct('k', 1, 'label_tr', 'parça', 'label_en', 'part');
            x = gbd.audit.result('calc.a', set, '', c, {'x'});
            tc.verifyEqual({x.state, x.value, x.reason_en}, {'not_evaluated', 120, 'not certain'});
            tc.verifyEqual(gbd.audit.result('calc.a', set, '', c, {'y'}).state, 'finding');
            r = judge(gbd.audit.result(), [tools(1), tool('calc.b', 'empty')]);
            tc.verifyEqual({r.state, r.cause}, {'not_evaluated', 'data'});
            % nothing in the design it applies to: said, and not passed
            r = judge(gbd.audit.result(), [tool('calc.a', 'empty'), tool('calc.b', 'empty')]);
            tc.verifyEqual({r.state, r.cause}, {'info', 'part'});
            r = judge(all(3), [tool('calc.a', 'empty'), tools(2)]);
            tc.verifyEqual(r.state, 'pass', 'the other kind of part is there');
            % a failed check decides, whatever else is missing
            bad = open;
            bad(1) = check('calc.a', 'x', 1, 'finding', 0.8, 1);
            r = judge(bad, tools);
            tc.verifyEqual({r.state, r.value, r.failed}, {'fail', 0.8, 1});
            tc.verifyEqual(r.margin, -0.2, 'AbsTol', 1e-12);
            tc.verifyEqual(r.distance, -0.2, 'AbsTol', 1e-12);
            % also one of a rough result, which says so
            bad(2) = unsure(2);
            r = judge(bad, tools);
            tc.verifyEqual({r.state, r.value}, {'fail', 0.8});
            tc.verifySubstring(r.reason_en, gbd.ui.str('audit_reason_rough', 'en'));
        end

        function testMarginSaysHowMuch(tc)
            % the worst of several, a largest value, and a limit of zero
            k = criterion({'calc.a:x'}, {});
            judge = @(checks) gbd.audit.evaluate(k, struct('tier', 'fast', 'checks', checks, 'tools', tool('calc.a', 'ran')));
            r = judge([check('calc.a', 'x', 1, 'pass', 1.5, 1), check('calc.a', 'x', 2, 'pass', 80, 100)]);
            tc.verifyEqual({r.state, r.value, r.sense, r.judged}, {'pass', 80, 'max', 2});
            tc.verifyEqual([r.margin, r.distance], [0.2, 20], 'AbsTol', 1e-12);
            tc.verifyEqual({r.much_tr, r.much_en}, {'sınıra %20 var', '20 % inside the limit'});
            r = judge([check('calc.a', 'x', 1, 'finding', 130, 100), check('calc.a', 'x', 2, 'finding', 0.6, 1)]);
            tc.verifyEqual({r.value, r.sense, r.failed}, {0.6, 'min', 2});
            r = judge(check('calc.a', 'x', 1, 'finding', -0.03, 0));
            tc.verifyEqual(r.margin, NaN);
            tc.verifyEqual(r.much_en, '0.03 below the limit');
            tc.verifyEqual(r.distance, -0.03, 'AbsTol', 1e-12);
            % of several with a limit of zero the worst, met or not
            r = judge([check('calc.a', 'x', 1, 'finding', -0.03, 0), check('calc.a', 'x', 2, 'finding', -0.08, 0)]);
            tc.verifyEqual(r.value, -0.08);
            r = judge([check('calc.a', 'x', 1, 'pass', 7, 0), check('calc.a', 'x', 2, 'pass', 3, 0)]);
            tc.verifyEqual({r.state, r.value}, {'pass', 3});
            % a part no load reaches is no reason to leave the others open
            free = gbd.calc.shared.limitCheck('x', {'S', 'S'}, Inf, 1, '–', 'min', {'n', 'n'}, true);
            free = gbd.audit.result('calc.a', struct('k', 2, 'label_tr', 'b', 'label_en', 'b'), '', free);
            tc.verifyEqual(free.state, 'nothing');
            r = judge([check('calc.a', 'x', 1, 'pass', 1.5, 1), free]);
            tc.verifyEqual({r.state, r.judged}, {'pass', 1});
            r = judge(free);
            tc.verifyEqual({r.state, r.cause}, {'info', 'part'});
        end

        function testCompanyLimitWithoutAValue(tc)
            % without a limit the value is shown and not judged; with one it is judged, and an own
            % limit takes the place of that of the page
            res = cachedRun(studyRegistry());
            A = study();
            r = A.rows(strcmp({A.rows.id}, 'overhaul'));
            tc.verifyEqual({r.state, r.cause, r.limit}, {'info', 'company', NaN});
            tc.verifyGreaterThan(r.value, 0);
            tc.verifyNotEmpty(r.reason_tr);
            slope = A.rows(strcmp({A.rows.id}, 'shaft_slope'));
            tc.verifyEqual(slope.state, 'info');
            tc.verifyGreaterThan(slope.value, 0);
            pitting = A.rows(strcmp({A.rows.id}, 'pitting')).value;
            for x = {r.value * 1.01, r.value * 0.99; 'fail', 'pass'}
                own = struct('overhaul', struct('value', x{1}, 'source', ''), ...
                    'pitting', struct('value', pitting * x{1} / r.value, 'source', 'x'));
                B = gbd.audit.run(res, struct('limits', own, 'only', {{'overhaul', 'pitting'}}));
                tc.verifyEqual({B.rows.state}, {x{2}, x{2}});
                tc.verifyEqual([B.rows.margin], [1 1] * (r.value / x{1} - 1), 'AbsTol', 1e-9);
                tc.verifyEqual(B.rows(strcmp({B.rows.id}, 'overhaul')).limit, x{1});
                % judged again from what was calculated, the same without calculating anything
                C = gbd.audit.judge(A, own);
                hit = ismember({C.rows.id}, {'overhaul', 'pitting'});
                tc.verifyTrue(isequaln(C.rows(hit), B.rows));
                tc.verifyTrue(isequaln(C.rows(~hit), A.rows(~hit)));
                tc.verifyEqual(C.counts.info, A.counts.info - 1);
                tc.verifyFalse(strcmp(x{2}, 'fail') && C.ok);
            end
            tc.verifyTrue(isequaln(gbd.audit.judge(C, struct()), A), 'and back');
        end

        function testEstimateNeverJudges(tc)
            % the slopes of another design give a number, and no verdict however bad it is
            res = cachedRun(studyRegistry());
            P = gbd.arch.parts(res);
            s = struct('name_tr', 'a', 'name_en', 'a', 'a', 'prop', 'b', 'mid', 'theta', 0, 'width', 10);
            for theta = [0 0.02]
                s.theta = theta;
                A = gbd.audit.run(res, struct('slopes', s, 'only', {{'teeth_tilted'}}));
                r = A.rows;
                tc.verifyEqual({r.state, r.cause, r.failed}, {'not_evaluated', 'estimate', 0});
                tc.verifySubstring(r.reason_en, 'estimate');
                tc.verifyEqual(A.slopes, s);
                if theta == 0
                    m = P.meshes(endsWith({P.meshes.key}, '_sp'));
                    want = min([m.ref.r.S_H / m.SH_min, m.ref.r.S_F1 / m.SF_min, m.ref.r.S_F2 / m.SF_min]);
                    tc.verifyEqual(r.value, want, 'RelTol', 1e-12);
                else
                    tc.verifyLessThan(r.value, 0.5);
                end
            end
        end

        function testStopsWhenAskedAndAtTheFirstFailure(tc)
            res = cachedRun(studyRegistry());
            seen = {};
            A = gbd.audit.run(res, struct('Progress', @(p) note(p)));
            tc.verifyFalse(A.complete);
            tc.verifyEqual(numel(seen), 3);
            tc.verifyEqual(A.rows(strcmp({A.rows.id}, 'pitting')).state, 'pass', 'what is there stays');
            late = A.rows(strcmp({A.rows.id}, 'bolts'));
            tc.verifyEqual({late.state, late.cause}, {'not_evaluated', 'stopped'});
            % the first blocking failure ends the check when that is asked for
            own = struct('root_endless', struct('value', 99, 'source', ''));
            A = gbd.audit.run(res, struct('limits', own, 'stop', true));
            tc.verifyFalse(A.ok);
            tc.verifyTrue(any(strcmp({A.used.state}, 'stopped')));
            tc.verifyError(@() gbd.audit.run(res, struct('nothing', 1)), 'gbd:audit:opt');
            tc.verifyError(@() gbd.audit.run([]), 'gbd:audit:noDesign');

            function stop = note(p)
                seen{end + 1} = p.title_en;
                stop = numel(seen) == 3;
            end
        end

        function testTheQuickComparisonLeavesTheHeatOut(tc)
            % without the temperatures the check finishes sooner and the bearings live longer
            res = designCase('M1');
            only = {{'bearing_life'}};
            t = tic;
            cold = gbd.audit.run(res, struct('only', only, 'heat', false));
            quick = toc(t);
            t = tic;
            hot = gbd.audit.run(res, struct('only', only));
            tc.verifyGreaterThanOrEqual(cold.rows.value, hot.rows.value);
            tc.log(1, sprintf('without the temperatures %.1f s, with them %.1f s', quick, toc(t)));
        end

        function testLoadMargin(tc)
            % the torque times the margin puts the first tooth criterion on its limit
            res = cachedRun(studyRegistry());
            A = study();
            tc.verifyGreaterThan(A.load_margin, 1);
            r = A.rows(strcmp({A.rows.id}, A.load_margin_id));
            power = 1 + any(strcmp(r.id, {'pitting', 'flank_static'}));
            tc.verifyEqual((r.value / r.limit)^power, A.load_margin, 'RelTol', 1e-12);
            in = gbd.calc.defaults(gbd.calc.planetary.spec());
            s = gbd.calc.planetary.designSets(res);
            for f = reshape(fieldnames(s.values), 1, [])
                in.(f{1}) = s.values.(f{1});
            end
            in.Ts_Nm = in.Ts_Nm * A.load_margin;
            c = gbd.calc.planetary.compute(in).checks;
            c = c(startsWith({c.id}, {'S_H', 'S_F'}));
            tc.verifyGreaterThan(min([c.value] ./ [c.limit]), 1 - 1e-3);
        end

        function testFastTierBudget(tc)
            % A design as "Hesapla" leaves it: the check takes what the settling calculated and
            % calculates the rest. 3 s, and on a machine slower than the one the app is made on as many
            % times that as a fixed calculation takes there. A faster machine gets no smaller limit:
            % GitHub's machines take 0.12 to 0.54 s for the fixed calculation, but all of them 2.4 to
            % 3.1 s for the check.
            HOME_SECONDS = 0.367;                           % referenceSeconds() there, 23 December 2026
            engines = {'study_t700', 'pt6a_1971', 'ct7_9', 't56_a1'};
            first = gbd.audit.run(libraryRun('pt6a_1971')).seconds;     % loads what a session loads once
            seconds = zeros(1, numel(engines));
            for k = 1:numel(engines)
                res = gbd.size.settle(libraryRun(engines{k}));
                A = gbd.audit.run(res);
                tc.verifyFalse(any(strcmp({A.used.state}, 'error')), engines{k});
                seconds(k) = A.seconds;
            end
            here = referenceSeconds();
            limit = 3 * max(1, here / HOME_SECONDS);
            fprintf('fast check of a settled design: %s s (%s); the first of a session, not settled: %.1f s\n', ...
                mat2str(round(seconds, 2)), strjoin(engines, ', '), first);
            fprintf('fixed calculation %.3f s (%.3f s at home): limit %.2f s\n', here, HOME_SECONDS, limit);
            tc.verifyLessThan(mean(seconds), limit);
        end

        function testOtherDesignsOfTheSearch(tc)
            % 6 designs over the masses of the search, the whole check and to the first failure in turn.
            res = cachedRun(studyRegistry());
            D = res.R.designs;
            [~, order] = sort(arrayfun(@(L) L.key.mass, D));
            pick = order(round(linspace(1, numel(D), 6)));
            for j = 1:6
                res.R.best = D(pick(j));
                A = gbd.audit.run(res, struct('stop', mod(j, 2) == 0));
                tc.verifyFalse(any(strcmp({A.used.state}, 'error')), sprintf('design %d', j));
            end
        end

        function testAllLibraryEngines(tc)
            for e = {'study_t700', 'pt6a_1971', 't56_a1', 'ct7_9'}
                res = libraryRun(e{1});
                if ~res.ok
                    fprintf('%s: no design\n', e{1});
                    continue
                end
                A = gbd.audit.run(res);
                wholeRows(tc, A);
                tc.verifyEmpty(A.unused, [e{1} ' ' strjoin(A.unused, ', ')]);
                bad = A.used(strcmp({A.used.state}, 'error'));
                tc.verifyEmpty(bad, [e{1} ' ' strjoin({bad.id}, ', ')]);
            end
        end

        function testDataNobodyPublishedAreAskedForByName(tc)
            % An engine of the library whose maker published no inertia of its turbine: the full
            % check names each value and who has it, and calls none of them wrong.
            res = libraryRun('rr250b17f');
            A = gbd.audit.run(res, struct('tier', 'final', 'only', {{'torsion_modes', 'sudden_stop', 'torque_step'}}));
            readableReasons(tc, A);
            tc.verifyEqual({A.rows.state}, repmat({'not_evaluated'}, 1, 3));
            for r = A.rows
                tc.verifySubstring(r.reason_en, 'Inertia (Power turbine), Inertia (Input coupling)');
                tc.verifySubstring(r.reason_en, 'Stiffness (Input line)');
                tc.verifySubstring(r.reason_en, 'makers of the engine');
                tc.verifySubstring(r.reason_tr, 'Atalet (Güç türbini)');
            end
            % the tolerances of its teeth, which are chosen with the company that makes them
            A = gbd.audit.run(res, struct('tier', 'final', 'only', {{'tolerance_stack'}}));
            tc.verifySubstring(A.rows.reason_en, 'Pinion thickness tolerance');
            tc.verifySubstring(A.rows.reason_en, 'not chosen yet');
        end

        function testOpenRowsOfEveryArrangementSayWhy(tc)
            for arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
                readableReasons(tc, gbd.audit.run(designCase(arch{1})));
            end
        end

        function testADesignWithoutPlanetsSaysSo(tc)
            A = gbd.audit.run(designCase('M3'), struct('only', {{'carrier_yield', 'planet_out'}}));
            tc.verifyEqual({A.rows.cause}, {'part', 'part'});
            tc.verifyEqual({A.rows.reason_en}, repmat({'This design has no planet gears.'}, 1, 2));
        end

        function testTheWarmHousingIsJudged(tc)
            % The criteria trust its strains only with the second method, so the full check runs
            % it. Without the toolbox the row says that it is missing.
            res = cachedRun(studyRegistry());
            A = gbd.audit.run(res, struct('tier', 'final', 'only', {{'housing_bend_hot', 'housing_stress_hot'}}));
            readableReasons(tc, A);
            tc.verifyTrue(any(strcmp({A.checks.checks.id}, 'second_method')));
            t = gbd.calc.shared.toolbox('pde');
            for r = A.rows
                if t.ok
                    tc.verifyNotEqual(r.state, 'not_evaluated', r.reason_en);
                    tc.verifyTrue(isfinite(r.value), r.id);
                else
                    tc.verifySubstring(r.reason_en, t.reason_en);
                end
            end
        end

        function testAccessoryGearboxIsJudgedAsDrawn(tc)
            % Its strength, and what the part plan finds on it and on its joint to the reducer.
            res = agbDesign('M2');
            opt = struct('tier', 'final', 'only', {{'accessory_strength'}});
            A = gbd.audit.run(res, opt);
            tc.verifyNotEqual(A.rows.state, 'not_evaluated', A.rows.reason_en);
            c = A.checks.checks;
            drawn = c(startsWith({c.id}, 'agb_'));
            tc.verifyTrue(all(ismember({'agb_mount_weak', 'agb_mount_none', 'agb_spline_short', 'agb_thin_rim'}, {drawn.id})));
            tc.verifyEmpty(A.unused, strjoin(A.unused, ', '));
            % without such a gearbox nothing is judged
            A = gbd.audit.run(rmfield(res, 'agb'), opt);
            tc.verifyEqual(A.rows.state, 'not_evaluated');
        end

        function testHousingVibration(tc)
            % a casting of aluminium by hand: 0.0762 mm and 20 g meet at 122.3 mm/s, which is 13.4 MPa
            in = struct('E_MPa', 70000, 'rho_kgm3', 2700, 'Sa_MPa', 30, 'Rm_MPa', 250, 'Cf', 1.25, 'Smin', 1, 'margin_pct', 10, ...
                'meshes', table({''}, 'VariableNames', {'a'}));
            v = gbd.audit.castVibration(in, 50, []);
            tc.verifyEqual(v.velocity, 122.25, 'AbsTol', 0.01);
            tc.verifyEqual(v.amplitude, 8 * 0.12225 * sqrt(70e9 * 2700) / 1e6, 'RelTol', 1e-4);
            tc.verifyEqual(v.borne, 21.87 / (1 - 21.87 / 250), 'RelTol', 1e-9);
            tc.verifyEqual(1 / v.safety, 13.4454 / 23.9664 + 0.25, 'RelTol', 1e-4);
            % at the velocity it stands the safety is just 1
            tc.verifyEqual(v.allowed / v.velocity * v.amplitude / v.borne + 0.25, 1, 'RelTol', 1e-9);
            none = gbd.audit.castVibration(in, 300, 283);
            tc.verifyEqual([none.allowed, none.test.stands], [0 0]);
            less = gbd.audit.castVibration(setfield(in, 'Smin', 1.25), 50, []); %#ok<SFLD>
            tc.verifyEqual(less.allowed / v.allowed, (1 / 1.25 - 0.25) / 0.75, 'RelTol', 1e-9, 'a higher safety allows less');
            % what the engine test may measure: in g above 255 Hz, in mm peak to peak below, at the frequency where an
            % accepted engine moves fastest; both numbers are the same velocity as v.allowed and the limit there
            v = gbd.audit.castVibration(in, 120, [95 283]);
            tc.verifyEqual({v.test.f_Hz, v.test.unit, v.test.limit}, {283, 'g', 20}, 'RelTol', 1e-9);
            tc.verifyEqual(v.test.stands, 2 * pi * 283 * v.allowed / 9806.65, 'RelTol', 1e-9);
            v = gbd.audit.castVibration(in, 180, [60 200]);
            tc.verifyEqual({v.test.f_Hz, v.test.unit, v.test.limit}, {200, 'mm', 0.1524}, 'RelTol', 1e-9);
            tc.verifyEqual(v.test.stands, v.allowed / (pi * 200), 'RelTol', 1e-9);
            v = gbd.audit.castVibration(in, 120, 20);               % it stands the limit at 20 Hz: where both limits meet
            tc.verifyEqual(v.test.f_Hz, 255.3, 'AbsTol', 0.1);
            tc.verifyEqual(v.test.stands / v.test.limit, v.allowed / v.velocity, 'RelTol', 1e-9);
            % the rows: met whatever the distance of the frequencies, open where the bound is not enough, also where the
            % steady stress alone is too much; never not met, for an engine may vibrate less
            res = designCase('M0');
            say = {'x', 'x'};
            rows = @(sigma, f) [gbd.calc.row('sigma_thin', say, 's', sigma, 'MPa', say, ''), gbd.calc.row('mode1', say, 'f', f, 'Hz', say, ''), ...
                gbd.calc.row('exc1', {'Pal geçişi', 'Blade passing'}, 'f', 95, 'Hz', say, ''), gbd.calc.row('fm1', {'A ile B', 'A and B'}, 'f', 3000, 'Hz', say, '')];
            one = struct('k', 1, 'label_tr', '', 'label_en', '');
            k = {50, 97, 'pass'; 50, 400, 'pass'; 120, 97, 'not_evaluated'; 210, 97, 'not_evaluated'};
            for j = 1:size(k, 1)
                out = struct('rows', rows(k{j, 1:2}), 'checks', gbd.calc.check('teeth', say, 'pass', 1, 1, '–', say));
                C = struct('res', res, 'tier', 'final', 'slopes', [], 'more', struct(), ...
                    'runs', struct('advanced_housingfea', struct('set', one, 'in', in, 'out', out)));
                x = gbd.audit.housingRows(C);
                tc.verifyEqual({x.id}, {'housing_vibration', 'mesh_vibration'});
                tc.verifyEqual({x.state}, {k{j, 3}, 'value'});
                tc.verifyEqual(contains(x(1).reason_en, 'Natural frequency 1 of'), j == 1 || j == 3);
                tc.verifyEqual(contains(x(1).reason_en, 'Blade passing'), j == 1 || j == 3);
                tc.verifyEqual(contains(x(2).reason_en, 'steady stress'), j == 4);
                tc.verifyFalse(contains([x.reason_tr, x.reason_en], {'NaN', '%s', 'audit_'}));
                tc.verifyEqual(contains(x(1).reason_en, 'does not rule out the design'), j == 3);
                tc.verifyEqual(contains(x(1).reason_en, 'fatigue condition'), j == 4);
                v = gbd.audit.castVibration(in, k{j, 1}, 95);
                tc.verifyEqual(x(2).value, 2 * pi * 3000 * v.allowed / 9806.65, 'RelTol', 1e-9);
            end
        end

        function testDetailedCheckOfTheStudy(tc)
            % the finite elements and the temperatures: every row that can be judged is, the
            % slopes of the housing come out, and their estimate for the same design agrees
            res = cachedRun(studyRegistry());
            A = gbd.audit.run(res, struct('tier', 'final'));
            wholeRows(tc, A);
            tc.verifyTrue(A.complete);
            tc.verifyEmpty(A.unused, strjoin(A.unused, ', '));
            tc.verifyFalse(any(strcmp({A.rows.cause}, 'later')));
            row = @(id) A.rows(strcmp({A.rows.id}, id));
            r = row('housing_ultimate');
            tc.verifyTrue(isfinite(r.value));
            y = row('housing_yield');
            s = gbd.calc.housingfea.strengthAt(gbd.calc.housingfea.hotWall(res));    % the casting as warm as it gets
            tc.verifyEqual(r.value / y.value, s.Rm * 310 / (s.Rp * 240) / 1.5, 'RelTol', 0.02);
            f = row('housing_fatigue');
            tc.verifyTrue(isfinite(f.value));
            r = row('housing_vibration');                   % met or open, an estimate on the safe side proves no failure
            tc.verifyTrue(isfinite(r.value) && ~strcmp(r.state, 'fail'));
            r = row('mesh_vibration');                      % shown, never judged
            tc.verifyTrue(isfinite(r.value) && any(strcmp(r.cause, {'company', 'data'})));
            tc.assertNotEmpty(A.slopes);
            tc.verifyEqual(numel(A.K), numel(A.slopes));
            tc.verifyTrue(all([A.K.K] >= [A.K.assumed]));
            B = gbd.audit.run(res, struct('slopes', A.slopes, 'only', {{'teeth_tilted'}}));
            tc.verifyEqual(B.rows.value, row('teeth_tilted').value, 'RelTol', 1e-6);
        end
    end
end

% ---------------------------------------------------------------- helpers

function varargout = broken(~) %#ok<STOUT>
error('test:stop', 'the planets broke');
end

function [x, C, n] = weakHousing(C)
% A calculation of the housing in which only the fatigue fails.
n = 2;
x = gbd.audit.result();
for k = 1:n
    load = {'rated', 'limit'};
    c = [gbd.calc.check('mesh_convergence', {'a', 'a'}, 'pass', 1, 8, '%', {'', ''}), ...
        gbd.calc.check('yield', {'a', 'a'}, 'pass', 1.4, 1, '–', {'', ''}), ...
        gbd.calc.check('fatigue', {'a', 'a'}, 'finding', 0.55, 1, '–', {'neden zayıf', 'why it is weak'})];
    x = [x, gbd.audit.result('advanced.housingfea', struct('k', k, 'label_tr', 'p', 'label_en', 'p'), load{k}, c)]; %#ok<AGROW>
end
end

function A = study()
% The fast check of the study, calculated once.
persistent kept
if isempty(kept)
    kept = gbd.audit.run(cachedRun(studyRegistry()));
end
A = kept;
end

function res = libraryRun(engine)
res = cachedRun(gbd.accept.inputsOf(engine));
end

function wholeRows(tc, A)
% Every row says what became of it: a state of the list, a reason in both languages unless it
% passed, numbers for what was judged.
readableReasons(tc, A);
for r = A.rows
    tc.verifyTrue(any(strcmp(r.state, {'pass', 'cured', 'fail', 'not_evaluated', 'info'})), r.id);
    if ~strcmp(r.state, 'pass')
        tc.verifyNotEmpty(strtrim(r.reason_tr), [r.id ' reason']);
        tc.verifyNotEmpty(strtrim(r.reason_en), [r.id ' reason']);
    end
    judged = any(strcmp(r.state, {'pass', 'cured', 'fail'}));
    tc.verifyEqual(isempty(r.cause), judged, [r.id ' cause']);
    if judged
        tc.verifyGreaterThan(r.judged, 0, r.id);
        tc.verifyEqual(r.failed > 0, strcmp(r.state, 'fail'), r.id);
        tc.verifyFalse(r.margin < -1e-12 && strcmp(r.state, 'pass'), r.id);
        tc.verifyFalse(r.margin > 1e-12 && strcmp(r.state, 'fail'), r.id);
    end
end
end

function e = entryAt(id)
T = gbd.tools.catalog();
e = T(strcmp({T.id}, id));
end

function c = pageChecks(res, e)
% The checks of a page over every input set it takes from the design.
S = e.calc();
c = gbd.calc.check();
sets = S.fromDesign(res);
if strcmp(e.id, 'calc.fits')
    sets = sets(1:numel(gbd.arch.parts(res).bearings));     % the seats of planets are trials
end
for s = reshape(sets, 1, [])
    in = gbd.calc.defaults(S);
    for f = reshape(intersect(fieldnames(s.values), fieldnames(in)), 1, [])
        in.(f{1}) = s.values.(f{1});
    end
    c = [c, reshape(e.compute(in).checks, 1, [])]; %#ok<AGROW>
end
end

function m = reserve(c)
% How far a check is inside its limit, as a share of it; Inf where that says nothing.
m = Inf;
if any(strcmp(c.state, {'pass', 'finding'})) && isfinite(c.value) && isfinite(c.limit) && c.limit ~= 0
    m = abs(c.value / c.limit - 1) * (2 * strcmp(c.state, 'pass') - 1);
end
end

function tf = same(a, b)
tf = isnumeric(a) && isscalar(a) && (isequaln(a, b) || abs(a - b) <= 1e-12 * max(1, abs(b)));
end

function k = criterion(from, needs)
% A criterion for the tests, with the checks from and needs.
k = gbd.audit.criteria();
k = k(strcmp({k.id}, 'pitting'));
[k.from, k.needs, k.optional] = deal(from, needs, {});
end

function x = check(tool, id, set, state, value, limit)
c = gbd.calc.check(id, {'ad', 'name'}, state, value, limit, '–', {'neden yok', 'why not'});
x = gbd.audit.result(tool, struct('k', set, 'label_tr', 'parça', 'label_en', 'part'), '', c);
end

function t = tool(id, state)
t = struct('id', id, 'title_tr', 'sayfa', 'title_en', 'page', 'state', state, 'reason_tr', 'hata', 'reason_en', 'error');
end
