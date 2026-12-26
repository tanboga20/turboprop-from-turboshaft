classdef GoalSearchTest < matlab.unittest.TestCase
%GOALSEARCHTEST The search finds the best design for a goal, and proves it where it says so.
%   On narrow spaces every design is built and measured one by one and the best taken; the
%   search has to give the same. The examples of the plan's independent review stand here too:
%   a goal or a face load factor that asks for a module far above the smallest one, and
%   measures that do not add up from stage to stage.

    properties (TestParameter)
        % architecture, planet count of the tooth sets ([] for any) and how many of them
        narrow = struct('M1', {{'M1', 3, 8}}, 'M4', {{'M4', [], 24}}, 'M0', {{'M0', [], 8}}, ...
            'M3', {{'M3', [], 4}}, 'M2', {{'M2', 3, 48}})
        goal = {'mass', 'efficiency', 'size', 'margin', 'overhaul', 'quiet'}
        engine = {'study_t700', 'pt6a_1971', 't56_a1', 'ct7_9'}
        every = reshape(cellstr(gbd.lib.engines().id), 1, [])
    end

    methods (Test)
        function testSameAsTryingEverything(tc, narrow, goal)
            % a few tooth sets with every module and width: the same value as the best of all
            [code, N, sets] = narrow{:};
            res = designCase(code, 'search');
            keep = @(c, X) few(X, N, sets);
            widths = [0.7 1.0];
            q = gbd.goal.spec(res.params, 'goal', goal, 'mass_pct', 60);
            F = gbd.goal.search(res, q, struct('keep', keep, 'widths', widths, 'steps', [], 'others', false, 'budget', 600));
            [best, n, mass] = everything(res, q, keep, widths);
            tc.verifyGreaterThan(n, 20, code);
            tc.assertNotEmpty(F.designs, code);
            at = sprintf('%s %s: %d designs', code, goal, n);
            if strcmp(goal, 'quiet')        % a gain nobody can be sure to hear leaves the lightest one
                heard = F.reference.value - best >= gbd.calc.noise.resolution();
                tc.verifyEqual(isempty(F.same), heard, at);
                if ~heard
                    tc.verifyTrue(F.designs(1).is_reference, at);
                    F.designs(1).value = F.same.value;
                end
            end
            tc.verifyEqual(F.designs(1).value, best, 'RelTol', 1e-9, at);
            tc.verifyLessThanOrEqual(F.designs(1).mass, 1.6 * res.R.best.mass.total * (1 + 1e-9), at);
            tc.verifyLessThanOrEqual(mass, 1.6 * res.R.best.mass.total * (1 + 1e-9));
            tc.verifyTrue(F.proven, at);
        end

        function testOneVariantOfTheFirstStageLeavesThoseOfTheSecond(tc)
            % plain planet bearings, and a first stage that takes a single module and width:
            % the search tries every one of the second stage beside it
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'pt6a_1971');
            reg.set('architecture', 'M2');
            res = gbd.run(reg);
            tc.assertTrue(res.ok, res.message);
            widths = [0.9 1.0];
            q = gbd.goal.spec(res.params, 'goal', 'mass', 'mass_pct', 60);
            c = res.catalog(strcmp({res.catalog.code}, 'M2'));
            X = c.space(res.params);
            st = X.stages{1};
            st.share = 1;
            G = gbd.goal.grid(X.in, st, struct('widths', widths, 'v_max', st.v_max, ...
                'oil', gbd.calc.efficiency.conditions(X.in)));
            single = sum(G.ok, 2) == 1;
            tc.assertTrue(any(single(X.P(:, 1))));
            k = find(single(X.P(:, 1)));
            k = k(unique(round(linspace(1, numel(k), 6))));
            keep = @(c, X) reshape(ismember(1:size(X.P, 1), k), [], 1);
            F = gbd.goal.search(res, q, struct('keep', keep, 'widths', widths, 'steps', [], 'others', false, 'budget', 600));
            [best, n] = everything(res, q, keep, widths);
            tc.verifyGreaterThan(n, 5);
            tc.verifyEqual(F.designs(1).value, best, 'RelTol', 1e-9);
            tc.verifyTrue(F.proven);
        end

        function testEachDesignIsJudgedWithItsFinalShafts(tc)
            % a few designs with their shafts sized for every condition: the search finds the best
            % of them, as trying everything does, though it sizes only those near the top. In
            % M1 every design has the same propeller shaft, in M3 the gear on it loads it too
            for code = {'M1', 'M3'}
                res = designCase(code{1});
                keep = @(c, X) few(X, [], 2);
                q = gbd.goal.spec(res.params, 'goal', 'efficiency', 'mass_pct', 60);
                F = gbd.goal.search(res, q, struct('keep', keep, 'widths', 0.8, 'steps', [], 'others', false, 'budget', 600));
                [best, n, mass] = everything(res, q, keep, 0.8);
                tc.verifyGreaterThan(n, 4, code{1});
                tc.assertNotEmpty(F.designs, code{1});
                tc.verifyEqual(F.designs(1).value, best, 'RelTol', 1e-9, code{1});
                tc.verifyEqual(F.designs(1).mass, mass, 'RelTol', 1e-9, code{1});
                tc.verifyTrue(F.proven, code{1});
                tc.verifyGreaterThan(F.counts.sized, 0, code{1});
                tc.verifyFalse(any(strcmp({F.log.cause}, 'shaft_deflection')), code{1});
            end
        end

        function testSmallestAxisOffsetLeavesTheLargerModules(tc)
            % an axis offset that the small modules of a tooth set do not reach: its larger ones
            % stay in the search, and the design is the best of all that reach it
            res = designCase('M0', 'search');
            res = gbd.run(archCase('M0', 4560, 1500, 'offset_min_mm', 1.15 * res.R.best.key.offset));
            tc.assertTrue(res.ok);
            keep = @(c, X) few(X, [], 8);
            widths = [0.7 1.0];
            for id = {'mass', 'efficiency'}
                q = gbd.goal.spec(res.params, 'goal', id{1}, 'mass_pct', 60);
                F = gbd.goal.search(res, q, struct('keep', keep, 'widths', widths, 'steps', [], 'others', false, 'budget', 600));
                [best, n] = everything(res, q, keep, widths);
                tc.verifyGreaterThan(n, 5, id{1});
                tc.assertNotEmpty(F.designs, id{1});
                tc.verifyTrue(F.proven);
                tc.verifyEqual(F.designs(1).value, best, 'RelTol', 1e-9, id{1});
                tc.verifyGreaterThanOrEqual(F.designs(1).L.key.offset, res.params.offset_min_mm);
            end
        end

        function testWholeSpaceOfOneArrangement(tc)
            % all tooth sets of M4 with three widths, for the mass: as every design tried
            res = designCase('M4', 'search');
            q = gbd.goal.spec(res.params, 'goal', 'mass');
            widths = [0.6 0.8 1.0];
            F = gbd.goal.search(res, q, struct('widths', widths, 'steps', [], 'others', false));
            best = everything(res, q, @(c, X) true(size(X.P, 1), 1), widths);
            tc.verifyTrue(F.proven);
            tc.verifyEqual(F.designs(1).value, best, 'RelTol', 1e-9);
            % at the width of the ordinary search the lightest of its designs comes back, once their
            % shafts are sized
            F = gbd.goal.search(res, q, struct('widths', 0.8, 'steps', [], 'others', false));
            least = min(arrayfun(@(L) gbd.size.candidate('M4', res.params, res.R.in, L).R.best.mass.total, ...
                res.R.designs));
            tc.verifyEqual(F.designs(1).value, least, 'RelTol', 1e-9);
        end

        function testLargeModuleIsNotCutOff(tc)
            % the strongest design within the mass allowance, and a high face load factor, take
            % modules far above the smallest that passes: no window hides them. Every width
            % ratio is open, as in the grid it is compared with
            params = designCase('M4', 'search').params;
            params.face_width_ratio = NaN;
            res = gbd.run(params);
            tc.assertTrue(res.ok, res.message_en);
            q = gbd.goal.spec(res.params, 'goal', 'margin', 'mass_pct', Inf);
            F = gbd.goal.search(res, q, struct('steps', [], 'others', false));
            % every variant there is: the largest reserve of the passing ones, whose module the
            % line speed limits, not the search
            X = res.catalog(strcmp({res.catalog.code}, 'M4')).space(res.params);
            st = X.stages{1};
            st.share = 1000 * res.params.P_MC_kW / X.in.P;
            G = gbd.goal.grid(X.in, st, struct('v_max', st.v_max));
            tc.verifyTrue(F.proven);
            tc.verifyEqual(F.designs(1).value, max(G.k(G.ok)), 'RelTol', 1e-9);
            tc.verifyGreaterThan(F.designs(1).value, 2);
            [r, c] = find(G.ok & G.k >= F.designs(1).value * (1 - 1e-9), 1);
            least = min(G.mn(G.ok(r, :) & G.psi == G.psi(c)));
            tc.verifyEqual(F.designs(1).stage.mn, G.mn(c));
            tc.verifyGreaterThanOrEqual(F.designs(1).stage.mn, 1.25 * least);
            hard = gbd.goal.search(res, gbd.goal.spec(res.params, 'goal', 'mass', 'mass_pct', Inf), ...
                struct('KHb', 2.5, 'steps', [], 'others', false));
            soft = gbd.goal.search(res, gbd.goal.spec(res.params, 'goal', 'mass', 'mass_pct', Inf), ...
                struct('steps', [], 'others', false));
            tc.verifyTrue(hard.proven);
            tc.verifyGreaterThan(hard.designs(1).mass, soft.designs(1).mass);
            tc.verifyEqual(hard.designs(1).stage.KHb, 2.5);
            % the choice of it is the same design again
            own = gbd.run(res.params, 'Choice', hard.designs(1).choice);
            tc.assertTrue(own.ok, own.message_en);
            best = own.R.best;
            best.mass = rmfield(best.mass, 'drawn');    % the opened design is weighed by its drawn parts too
            tc.verifyEqual(best, hard.designs(1).L, 'RelTol', 1e-12);
        end

        function testStopsAtTheBudgetAndSaysSo(tc)
            % the end is counted work, with what the last checks may add to it
            res = designCase('M1', 'search');
            F = gbd.goal.search(res, gbd.goal.spec(res.params, 'goal', 'overhaul'), struct('budget', 15));
            tc.verifyGreaterThan(F.counts.work, 15);
            tc.verifyLessThan(F.counts.work, 30);
            tc.verifyFalse(F.proven);
            tc.assertNotEmpty(F.designs);
            tc.verifyGreaterThanOrEqual(F.bound_left, F.designs(1).value);
        end

        function testASlowComputerFindsTheSame(tc)
            % the search ends with the work it has counted, not with the time: held up on the way
            % for longer than its budget, it gives the same result to the last bit
            res = designCase('M1', 'search');
            q = gbd.goal.spec(res.params, 'goal', 'overhaul');
            opt = struct('reference', gbd.goal.lightest(res), 'budget', 10);
            fast = gbd.goal.search(res, q, opt);
            tc.assertFalse(fast.proven);                % its work ends it, not a proof
            asked = 0;
            opt.Stop = @slow;
            late = gbd.goal.search(res, q, opt);
            tc.verifyGreaterThan(late.seconds, 12);
            tc.verifyTrue(isequaln(rmfield(late, 'seconds'), rmfield(fast, 'seconds')));

            function tf = slow()
                tf = false;
                asked = asked + 1;
                if any(asked == [1 20 100])
                    pause(4);
                end
            end
        end

        function testEveryStepOfASearchCountsWork(tc)
            % for every architecture and every kind of check; a proof keeps the weights that decide
            % what "Calculate" finds, and its M3 looks five times as long at each design
            codes = {gbd.arch.catalog().code};
            for kind = {'', 'app', 'lasts', 'agb'}
                W = gbd.goal.work(false, codes, {'cost', 'quiet'}, {'cost', 'overhaul', 'efficiency'}, kind{1});
                for f = {'open', 'built', 'sized', 'measure', 'bounds', 'fast', 'dry', 'final'}
                    tc.verifySize(W.(f{1}), [1 numel(codes)], f{1});
                    tc.verifyGreaterThan(W.(f{1}), 0, f{1});
                end
                tc.verifyGreaterThan([W.start, W.step, W.quick], 0);
            end
            P = gbd.goal.work(true, {'M1', 'M2'}, {'mass'}, {}, '');
            tc.verifyEqual([P.step, P.built, P.sized, P.final], [0.005 0.02 0.02 0.2 0.2 0.3 0.3]);
            tc.verifyEqual([P.start, P.open, P.measure, P.bounds], zeros(1, 7));
            tc.verifyEqual(gbd.goal.work(true, {'M1', 'M3'}, {'mass'}, {}, '').step, 0.025);
        end

        function testStopKeepsWhatWasFound(tc)
            % stopped at once: the lightest design, with its choice, and nothing thrown; with a
            % condition that one does not keep, no design and that there may still be one; a
            % limit that no design of the space can keep is named even so
            res = designCase('M4', 'search');
            q = gbd.goal.spec(res.params, 'goal', 'efficiency');
            F = gbd.goal.search(res, q, struct('Stop', @() true));
            tc.verifyTrue(F.stopped);
            tc.verifyFalse(F.proven);
            tc.verifyTrue(F.designs(1).is_reference);
            short = setfield(q, 'D_max', res.R.best.env.D_z - 1); %#ok<SFLD>
            no = gbd.goal.search(res, short, struct('Stop', @() true));
            tc.verifyEmpty(no.designs);
            [~, en] = gbd.goal.noDesign(no);
            tc.verifySubstring(en, gbd.ui.str('goal_cause_D_max', 'en'));
            q.life_min = 1.01 * gbd.goal.measures(res, {'overhaul'}).overhaul.value;
            no = gbd.goal.search(res, q, struct('Stop', @() true));
            tc.verifyEmpty(no.designs);
            [tr, en] = gbd.goal.noDesign(no);
            tc.verifySubstring(tr, gbd.ui.str('goal_none_stopped', 'tr'));
            tc.verifySubstring(en, gbd.ui.str('goal_none_stopped', 'en'));
            own = gbd.run(res.params, 'Choice', F.reference.choice);     % the same design, its shafts sized
            tc.verifyEqual(own.R.best, designCase('M4').R.best, 'RelTol', 1e-12);
        end

        function testAStoppedStepKeepsTheBestFound(tc)
            % stopped anywhere: a mass step not searched to its end shows the best design found so
            % far within its mass, whichever step found it, and says so; so does one whose work
            % was over at once. The step without a mass allowance then shows none, and no design
            % has its role
            res = designCase('M4', 'search');
            q = gbd.goal.spec(res.params, 'goal', 'efficiency', 'mass_pct', 25);
            low = gbd.goal.lightest(res);
            whole = gbd.goal.search(res, q, struct('reference', low, 'budget', 600));
            tc.assertTrue(whole.proven);
            tc.verifyTrue(all([whole.steps.searched]) && all([whole.steps.proven]));
            begun = 0;
            asked = 0;
            seen = struct('late', 0, 'open', 0);
            for at = [1 1 2 3 3 4 4; 0 30 3 1 40 0 3]     % the step to stop in and after how many questions
                [begun, asked] = deal(0);
                F = gbd.goal.search(res, q, struct('reference', low, 'budget', 600, 'Progress', @count, 'Stop', @stop));
                verifyBestSoFar(tc, F, low, 'stopped');
                if F.stopped && at(1) > 1           % the first step had come to its end
                    tc.verifyTrue(F.proven);
                    tc.verifyEqual(F.designs(1).value, whole.designs(1).value, 'RelTol', 1e-12);
                    wide = F.steps([F.steps.pct] >= 25 & [F.steps.searched]);
                    tc.verifyLessThanOrEqual([wide.value], whole.designs(1).value * (1 + 1e-12));
                end
                seen.late = seen.late + any(~[F.steps.searched]);
                seen.open = seen.open + any([F.steps.searched] & ~[F.steps.proven]);
            end
            tc.verifyGreaterThan([seen.late, seen.open], 0);        % both cases were there

            function count(what, ~)
                begun = begun + strcmp(what, 'steps');
            end
            function tf = stop()
                asked = asked + (begun >= at(1));
                tf = asked > at(2);
            end
        end

        function testTheEndOfTheWorkKeepsTheBestFound(tc)
            % the same when the work is used up: at once, and somewhere on the way
            res = designCase('M4', 'search');
            q = gbd.goal.spec(res.params, 'goal', 'efficiency', 'mass_pct', 25);
            low = gbd.goal.lightest(res);
            F = gbd.goal.search(res, q, struct('reference', low, 'budget', 0));
            tc.verifyFalse(F.stopped);
            tc.verifyFalse(any([F.steps.searched]));
            tc.verifyEqual(F.designs.roles, {'lightest'});
            tc.verifyTrue(F.designs.is_reference);
            verifyBestSoFar(tc, F, low, 'time');
            whole = gbd.goal.search(res, q, struct('reference', low, 'budget', 600));
            for share = [0.1 0.4]
                F = gbd.goal.search(res, q, struct('reference', low, 'budget', share * whole.counts.work));
                tc.verifyFalse(F.stopped || all([F.steps.proven]));
                verifyBestSoFar(tc, F, low, 'time');
            end
        end

        function testWithoutADesignForTheGoalTheLightestOneThatPassesIsShown(tc)
            % the work ends and every design tried for the goal failed its check: the lightest design that
            % passes stands in, and its text says so. The lightest of all fails, so it is no answer
            res = designCase('M4', 'search');
            q = gbd.goal.spec(res.params, 'goal', 'efficiency', 'mass_pct', 25);
            low = gbd.goal.lightest(res);
            opt = struct('reference', low, 'budget', 24, 'steps', [], 'others', false, ...
                'fast', @check, 'kind', 'app');         % some seconds of work for each check
            F = gbd.goal.search(res, q, opt);
            tc.verifyFalse(F.proven);
            tc.assertNotEmpty(F.designs);
            d = F.designs(1);
            tc.verifyTrue(d.stand_in);
            tc.verifyFalse(any([F.designs(2:end).stand_in]));
            tc.verifyFalse(d.is_reference);
            tc.verifyEqual(d.value, d.M.efficiency.value);
            for g = {'tr', 'en'}
                tc.verifySubstring(d.X.(['why_' g{1}]), sprintf(gbd.ui.str('goal_so_far_none', g{1}), gbd.ui.fmt(0.4, g{1})));
            end
            q.goal = 'mass';
            opt.budget = 600;
            light = gbd.goal.search(res, q, opt).designs(1);
            tc.verifyEqual(d.L.t, light.L.t);
            tc.verifyEqual(d.stage, light.stage);
            tc.verifyEqual(d.mass, light.mass, 'RelTol', 1e-12);

            function [ok, value, why] = check(r, value)
                why = struct('cause', 'mass', 'value', 1, 'limit', 0);
                ok = value > 10 && ~isequal(r.R.best.t, low.r.R.best.t);     % the masses [kg], not the losses [%]
            end
        end

        function testTheStepAskedForGetsTheWorkTheOthersLeave(tc)
            % the share of the step asked for ends before its proof: it is searched again with the
            % work that the proven steps did not need
            res = designCase('M4', 'search');
            q = gbd.goal.spec(res.params, 'goal', 'efficiency', 'mass_pct', 25);
            opt = struct('reference', gbd.goal.lightest(res), 'budget', 600, 'others', false);
            whole = gbd.goal.search(res, q, opt);
            alone = opt;
            alone.steps = [];                           % the step asked for, with all the work
            need = gbd.goal.search(res, q, alone).counts.work;
            alone.budget = 0.5 * need;
            tc.assertFalse(gbd.goal.search(res, q, alone).proven);
            tc.assertNumElements(whole.steps, 4);
            opt.budget = 0.5 * need * 5 / 2;            % its share is 2/5 of it
            F = gbd.goal.search(res, q, opt);
            tc.verifyTrue(F.proven);
            tc.verifyEqual(F.designs(1).value, whole.designs(1).value, 'RelTol', 1e-12);
            tc.verifyEqual(F.bound_left, whole.bound_left, 'RelTol', 1e-12);
        end

        function testEachDesignIsCheckedOnce(tc)
            % a check takes seconds: what it said holds for every mass step, and no design it
            % refused is shown, not even by a search that was stopped
            res = designCase('M4', 'search');
            q = gbd.goal.spec(res.params, 'goal', 'efficiency', 'mass_pct', 25);
            free = gbd.goal.search(res, q, struct('budget', 600));
            m = free.designs(1).stage.mn;
            seen = {};
            opt = struct('budget', 600, 'fast', @check);
            F = gbd.goal.search(res, q, opt);
            tc.verifyNumElements(unique(seen), numel(seen));
            tc.verifyTrue(any(strcmp({F.log.cause}, 'mass')));
            verifyRefused(F);
            [seen, n] = deal({}, 0);
            opt.Stop = @stop;
            verifyRefused(gbd.goal.search(res, q, opt));

            function [pass, value, why] = check(r, value)
                seen{end + 1} = jsonencode({r.R.best.t, r.R.in.stage});
                pass = r.R.in.stage.mn ~= m;
                why = struct('cause', 'mass', 'value', 2, 'limit', 1);
            end
            function tf = stop()
                n = n + 1;
                tf = n > 60;
            end
            function verifyRefused(G)
                for d = G.designs(~[G.designs.is_reference])
                    tc.verifyNotEqual(d.stage.mn, m, strjoin(d.roles));
                end
            end
        end

        function testConditionsAreKept(tc)
            % each condition holds in every design shown; one no design keeps gives none, with
            % the nearest and what to do in words
            res = designCase('M4', 'search');
            free = gbd.goal.search(res, gbd.goal.spec(res.params, 'goal', 'efficiency'));
            D = free.designs(1);
            q = gbd.goal.spec(res.params, 'goal', 'efficiency', 'mass_pct', 5);
            q.D_max = 0.97 * D.L.env.D_z;
            F = gbd.goal.search(res, q);
            tc.assertNotEmpty(F.designs);
            for d = F.designs(~cellfun(@(r) any(strcmp(r, 'lightest')), {F.designs.roles}))
                tc.verifyLessThanOrEqual(d.L.env.D_z, q.D_max);
                if any(ismember(d.roles, {'best', 'other', 'step_10'}))
                    tc.verifyLessThanOrEqual(d.mass, 1.1 * res.R.best.mass.total * (1 + 1e-9));
                end
            end
            tc.verifyLessThanOrEqual(F.designs(1).mass, 1.05 * res.R.best.mass.total * (1 + 1e-9));
            tc.verifyGreaterThanOrEqual(F.designs(1).value, D.value);
            q = gbd.goal.spec(res.params, 'goal', 'mass', 'eta_min', 99.99);
            F = gbd.goal.search(res, q, struct('steps', [], 'others', false));
            tc.verifyEmpty(F.designs);
            [tr, en] = gbd.goal.noDesign(F);
            verifySays(tc, tr, {'tasarım bulunamadı', 'Koşulu gevşet'});
            verifySays(tc, en, {'No design', 'condition'});
        end

        function testLogNamesEveryBetterDesign(tc)
            % every variant whose bound is better than the winner was opened: it is in the log
            % with its cause, or it was built and is no better
            res = designCase('M0', 'search');
            q = gbd.goal.spec(res.params, 'goal', 'mass');
            F = gbd.goal.search(res, q, struct('steps', [], 'others', false));
            tc.verifyTrue(F.proven);
            for l = F.log
                tc.verifyLessThanOrEqual(l.bound, F.designs(1).value * (1 + 1e-9));
                tc.verifyNotEmpty(l.cause);
            end
            tc.verifyTrue(issorted([F.log.bound]));
            % a time to the overhaul a little longer than that of the lightest design: the
            % lightest one is in the log
            res = designCase('M4', 'search');
            low = gbd.goal.lightest(res);
            q = gbd.goal.spec(res.params, 'goal', 'mass', ...
                'life_min', 1.01 * gbd.goal.measures(low.r, {'overhaul'}).overhaul.value);
            F = gbd.goal.search(res, q, struct('steps', [], 'others', false));
            tc.assertNotEmpty(F.designs);
            tc.verifyGreaterThanOrEqual(F.designs(1).M.overhaul.value, q.life_min);
            tc.assertNotEmpty(F.log);
            tc.verifyTrue(any(strcmp({F.log.cause}, 'life_min')));
            tc.verifyLessThanOrEqual(min([F.log.bound]), low.r.R.best.mass.total * (1 + 1e-9));
            tc.verifyLessThanOrEqual([F.log.bound], F.designs(1).value * (1 + 1e-9));
            tc.verifyTrue(issorted([F.log.bound]));
        end

        function testNoGoalFindsALighterDesignOrLoosensACheck(tc, engine)
            % the engines of the library: no design found for any goal is lighter than what the search
            % for the least mass says is possible, and each stands every check of an ordinary run
            % when it is built again with the same inputs
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, engine);
            reg.set('architecture', 'auto');
            res = gbd.run(reg);
            tc.assertTrue(res.ok, res.message_en);
            low = gbd.goal.lightest(res);
            tc.verifyEqual(low.r.R.best, res.R.best);   % its face widths are free: the design of the run
            floor_ = NaN;
            seen = {};
            [all_, proven] = deal(cell(1, 0));
            for id = {'mass', 'efficiency', 'overhaul', 'size', 'cost', 'margin', 'quiet', 'mix'}
                q = gbd.goal.spec(res.params, 'goal', id{1});
                F = gbd.goal.search(res, q, struct('reference', low, 'budget', 8 + 112 * strcmp(id{1}, 'efficiency')));
                at = [engine ' ' id{1}];
                tc.assertNotEmpty(F.designs, at);
                least = F.reference.mass;
                if strcmp(id{1}, 'mass')
                    floor_ = F.bound_left;
                    tc.verifyLessThanOrEqual(F.designs(1).mass, least * (1 + 1e-9), at);
                    fprintf('GoalSearchTest: %s, the run %.3f kg, the search for the mass %.3f kg, not below %.3f kg\n', ...
                        engine, least, F.designs(1).mass, floor_);
                end
                tc.verifyGreaterThanOrEqual(min([F.designs.mass]), floor_ * (1 - 1e-9), at);
                all_ = [all_, num2cell(F.designs)]; %#ok<AGROW>
                if F.proven && ~strcmp(id{1}, 'mix')
                    proven{end + 1} = F; %#ok<AGROW>
                end
                for d = F.designs
                    key = jsonencode({d.choice.arch, d.choice.teeth, d.choice.stage});
                    if any(strcmp(seen, key))
                        continue
                    end
                    seen{end + 1} = key; %#ok<AGROW>
                    own = gbd.run(reg, 'Choice', d.choice);
                    tc.verifyTrue(own.ok, [at ' ' own.message_en]);
                    tc.verifyEqual(own.params, res.params, at);
                    if own.ok
                        tc.verifyEqual(own.R.best.mass.total, d.mass, 'RelTol', 1e-9, at);
                        for e = reshape(own.trace, 1, [])
                            tc.verifyTrue(all([e.checks.pass]), [at ' ' e.id]);
                        end
                    end
                end
            end
            % how many different designs the goals reach in that time depends on the computer; one
            % beside the lightest is needed for the comparison below to say anything
            tc.verifyGreaterThan(numel(seen), 1);
            % what is proven for a goal is not beaten by a design found for another one: at no
            % mass step, but for the 5 dB below which two designs count as equally quiet
            for k = 1:numel(proven)
                F = proven{k};
                sense = F.goal.sense;
                apart = 1e-9 * abs(F.reference.value) + 5 * strcmp(F.goal.id, 'quiet');
                for s = F.steps([F.steps.searched] & [F.steps.proven])
                    for d = all_
                        M = d{1}.M;
                        if isfield(M, F.goal.id) && d{1}.mass <= (1 + s.pct / 100) * least
                            v = M.(F.goal.id).value;
                            tc.verifyGreaterThanOrEqual(sense * v, sense * s.value - apart, ...
                                sprintf('%s %s +%g %%: %g against %g', engine, F.goal.id, s.pct, v, s.value));
                        end
                    end
                end
            end
            % the whole way of the app: the goal and its allowance are inputs, and the run shows the
            % design found for them with its mass and what it gains. The other engines would take
            % their two minutes each; the T700 does so in GoalCheckTest
            if ~strcmp(engine, 'pt6a_1971')
                return
            end
            reg.set('objective', 'efficiency');
            reg.set('goal_mass_pct', 25);
            res = gbd.run(reg);
            tc.assertTrue(res.ok, [engine ' ' res.message_en]);
            tc.assertNotEmpty(res.goal);
            d = res.goal.designs(1);
            tc.verifyEqual(res.arch, d.arch, engine);
            [opened, found] = deal(res.R.best, d.L);
            opened.mass = rmfield(opened.mass, 'drawn');    % the opened design is weighed by its drawn parts too
            found.mass = rmfield(found.mass, intersect({'drawn'}, fieldnames(found.mass)));     % the lightest one as well
            tc.verifyEqual(opened, found, 'RelTol', 1e-12, engine);
            tc.verifyTrue(any(strcmp(d.roles, 'best')), engine);
            tc.verifyLessThanOrEqual(d.mass, 1.25 * res.goal.reference.mass * (1 + 1e-9), engine);
            tc.verifyLessThanOrEqual(d.value, res.goal.reference.value, engine);
            tc.verifyNotEmpty(d.X.why_tr, engine);
            if ~d.is_reference
                tc.verifyEqual(res.mode, 'chosen', engine);
            end
        end

        function testLightestVariesTheWidthToo(tc)
            % the reference of every goal: never heavier than the ordinary run's design, the best
            % of every module and width, and kept while the inputs stay
            res = designCase('M4', 'search');
            low = gbd.goal.lightest(res);
            tc.verifyTrue(low.proven);
            F = gbd.goal.search(res, gbd.goal.spec(res.params, 'goal', 'mass'), struct('steps', [], 'others', false));
            tc.verifyEqual(low.r.R.best.mass.total, F.designs(1).mass, 'RelTol', 1e-9);
            tc.verifyLessThanOrEqual(low.r.R.best.mass.total, res.R.best.mass.total * (1 + 1e-9));
            res.params.objective = 'quiet';
            tc.verifyEqual(callsOf(@() gbd.goal.lightest(res), 'gbd.goal.search'), 0);
            again = gbd.goal.lightest(res);
            tc.verifyEqual(again.choice.teeth, low.choice.teeth);
            tc.verifyEqual(again.stage, low.stage);
            F = gbd.goal.search(res, gbd.goal.spec(res.params, 'goal', 'mass'), struct('reference', low));
            tc.verifyTrue(F.designs(1).is_reference);       % found again, it is the reference
            tc.verifyTrue(all([F.steps.proven]));
            tc.verifyEmpty(F.beyond);
        end

        function testAllowanceNeverCutsInSilence(tc)
            % a better design beyond the mass allowance is named with its mass and its gain
            res = designCase('M4', 'search');
            q = gbd.goal.spec(res.params, 'goal', 'efficiency', 'mass_pct', 5);
            F = gbd.goal.search(res, q);
            free = F.steps(isinf([F.steps.pct]));
            tc.assertLessThan(free.value, F.designs(1).value);
            tc.verifyTrue(F.beyond.better);
            tc.verifyEqual([F.beyond.value, F.beyond.mass, F.beyond.design], [free.value, free.mass, free.design]);
            n = @(x) gbd.ui.fmt(x, 'tr', 'Significant', 3);
            verifySays(tc, F.beyond.text_tr, {'Kütle payını kaldırırsan', [n(free.mass) ' kg'], ['%' n(free.value)], ['%' n(F.designs(1).value)]});
            % a condition only heavier designs keep: no design, and the sentence says which mass does
            q = gbd.goal.spec(res.params, 'goal', 'efficiency', 'mass_pct', 1, 'eta_min', 100 - free.value * (1 + 1e-6));
            F = gbd.goal.search(res, q);
            tc.assertEmpty(F.designs);
            tc.verifyTrue(F.beyond.better);
            [tr, en] = gbd.goal.noDesign(F);
            verifySays(tc, tr, {'Kütle payını kaldırırsan', 'koşulları sağlar'});
            verifySays(tc, en, {'Without the mass allowance'});
            % nothing better beyond it, for certain and not
            step = @(pct, v, sure) struct('pct', pct, 'value', v, 'mass', 100, 'design', 1, 'proven', sure, 'searched', true);
            g = gbd.goal.catalog('margin');
            q = gbd.goal.spec(struct(), 'goal', 'margin');
            b = gbd.goal.beyond([step(50, 2, true), step(Inf, 2, true)], q, g);
            tc.verifyFalse(b.better);
            tc.verifyEqual(b.text_en, gbd.ui.str('goal_beyond_none', 'en'));
            b = gbd.goal.beyond([step(50, 2, true), step(Inf, 2, false)], q, g);
            tc.verifyEqual(b.text_en, gbd.ui.str('goal_beyond_open', 'en'));
            b = gbd.goal.beyond([step(50, 2, true), step(Inf, 2.5, true)], q, g);      % more is better here
            tc.verifyTrue(b.better);
            b = gbd.goal.beyond([step(50, 2, true), step(Inf, 2.001, true)], q, g);    % both read 2
            tc.verifyFalse(b.better);
            verifySays(tc, b.text_tr, {'sonucu değiştirmez', '100 kg'});
            tc.verifyEmpty(gbd.goal.beyond([step(50, 2, true), step(Inf, 3, true)], gbd.goal.spec(struct(), ...
                'goal', 'margin', 'mass_pct', Inf), g));
        end

        function testDesignsAreDistinctAndExplained(tc)
            res = designCase('M1', 'search');
            F = gbd.goal.search(res, gbd.goal.spec(res.params, 'goal', 'efficiency'));
            D = F.designs;
            tc.verifyGreaterThanOrEqual(numel(D), 3);
            tc.verifyTrue(any(cellfun(@(r) any(strcmp(r, 'lightest')), {D.roles})));
            for i = 1:numel(D)
                for j = i + 1:numel(D)
                    [~, at] = gbd.goal.distinct(D(i), D(j));
                    tc.verifyEqual(at, 2);
                end
                tc.verifyNotEmpty(D(i).X.why_tr);
                tc.verifyNotEmpty(D(i).X.why_en);
                tc.verifyEqual({D(i).X.trade.id}, intersect({D(i).X.trade.id}, fieldnames(D(i).M).', 'stable'));
            end
            % one that is hardly heavier than the lightest does not take its place
            low = F.reference;
            near = setfield(low, 'is_reference', false); %#ok<SFLD>
            [near.mass, near.roles] = deal(1.005 * low.mass, {'other'});
            [two, at] = gbd.goal.distinct(near, low);
            tc.verifyEqual([at, two.mass], [2, near.mass, low.mass]);
            tc.verifyEqual(two(1).roles, {'other'});
            [~, at] = gbd.goal.distinct(low, low);
            tc.verifyEqual(at, 1);
            % nor does one stand for a design within a mass that it is over itself
            step = setfield(near, 'mass', low.mass); %#ok<SFLD>
            [~, at] = gbd.goal.distinct(near, step);
            tc.verifyEqual(at, 1);
            [~, at] = gbd.goal.distinct(near, step, near.mass);
            tc.verifyEqual(at, 1);
            [two, at] = gbd.goal.distinct(near, step, 1.001 * low.mass);
            tc.verifyEqual([at, two.mass], [2, near.mass, low.mass]);
            % the steps rise in mass and do not get worse
            v = [F.steps.value];
            tc.verifyTrue(issorted(-v) || max(diff(v)) <= 1e-9);
            most = (1 + [F.steps.pct] / 100) * res.R.best.mass.total * (1 + 1e-9);
            tc.verifyLessThanOrEqual([F.steps.mass], most);
            tc.verifyLessThanOrEqual([D([F.steps.design]).mass], most);
        end

        function testNoHeavierDesignForAnEqualValue(tc)
            % a heavier design stands for the goal, or for a mass step, only when it runs longer to its
            % overhaul than the lightest one: else the lightest stands there. The PT6A has few such
            % designs (one of 42.5 kg with the larger QJ of its bore), and it need not find one
            % with so little work
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'pt6a_1971');
            reg.set('architecture', 'M2');
            F = gbd.goal.search(gbd.run(reg), gbd.goal.spec(struct(), 'goal', 'overhaul'), ...
                struct('steps', [10 25], 'others', false, 'budget', 12));
            low = F.reference.value;
            for d = [F.designs(1), F.designs([F.steps([F.steps.searched]).design])]
                tc.verifyEqual(d.is_reference, d.value == low, sprintf('%.3f kg, %.1f h', d.mass, d.value));
                tc.verifyGreaterThanOrEqual(d.value, low);
            end
        end

        function testReasonsNameTheTwoLargestCauses(tc)
            res = designCase('M4', 'search');
            F = gbd.goal.search(res, gbd.goal.spec(res.params, 'goal', 'efficiency'));
            d = F.designs(1);
            c = d.X.causes;
            a = [d.M.efficiency.items.value] - [F.reference.M.efficiency.items.value];
            tc.verifyEqual([c.change], sort(a(a < 0)), 'AbsTol', 1e-12);
            tc.verifySubstring(d.X.why_tr, c(1).name_tr);
            tc.verifySubstring(d.X.why_en, c(1).name_en);
        end

        function testMixOfOneGoalIsThatGoal(tc)
            res = designCase('M4', 'search');
            opt = struct('steps', [], 'others', false);
            for g = {'mass', 'efficiency', 'margin'}
                a = gbd.goal.search(res, gbd.goal.spec(res.params, 'goal', g{1}), opt);
                q = gbd.goal.spec(res.params, 'goal', 'mix', 'weights', struct(g{1}, 3));
                b = gbd.goal.search(res, q, opt);
                tc.verifyEqual(b.designs(1).M.(g{1}).value, a.designs(1).value, 'RelTol', 1e-9, g{1});
            end
        end

        function testCheapestDesign(tc)
            % the cost is that of the production plan; its bound proves nothing, so the search
            % ends with its work, with a design that is no dearer than the lightest one
            res = designCase('M4', 'search');
            q = gbd.goal.spec(res.params, 'goal', 'cost');
            F = gbd.goal.search(res, q, struct('steps', [], 'others', false, 'budget', 60));
            tc.verifyTrue(F.goal.available && ~F.goal.bounded);
            tc.assertNotEmpty(F.designs);
            d = F.designs(1);
            fprintf('cheapest: %.0f TRY, %.2f kg; lightest: %.0f TRY, %.2f kg; %d measured in %.0f s\n', ...
                d.value, d.mass, F.reference.value, F.reference.mass, F.counts.measured, F.seconds);
            tc.verifyLessThanOrEqual(d.value, F.reference.value);
            tc.verifyGreaterThan(F.counts.measured, 0);
            r = gbd.goal.asResult(res.params, d.arch, d.in, d.L, d.stage);
            Q = gbd.prod.plan(gbd.cad.partPlan(r), [], r);
            cost = 0;                               % every line with a price; some prices nobody publishes
            for part = Q.items(~strcmp(arrayfun(@(i) i.part.make_buy, Q.items, 'UniformOutput', false), 'buy'))
                lines = part.cost.lines;
                cost = cost + sum([lines(~isnan([lines.price])).cost]) * max([part.part.qty, 1]);
            end
            tc.verifyEqual(d.value, cost, 'RelTol', 1e-9);
        end

        function testChecksEliminateAndCost(tc)
            % the two checks of the full audit as stand-ins: one refuses the lightest design, one
            % adds 2 kg; the best is then the best of what they leave, and a check may not better
            res = designCase('M4', 'search');
            q = gbd.goal.spec(res.params, 'goal', 'mass');
            opt = struct('steps', [], 'others', false);
            free = gbd.goal.search(res, q, opt);
            z = free.designs(1).L.t.zs;
            why = struct('cause', 'mass', 'value', 1, 'limit', 0);
            opt.fast = @(r, v) deal(r.R.best.t.zs ~= z, v, why);
            opt.final = @(r, v) deal(true, v + 2, []);
            F = gbd.goal.search(res, q, opt);
            tc.verifyTrue(F.proven);
            tc.verifyNotEqual(F.designs(1).L.t.zs, z);
            tc.verifyGreaterThan(F.designs(1).mass, free.designs(1).mass);
            opt.final = @(r, v) deal(true, v - 1, []);
            tc.verifyError(@() gbd.goal.search(res, q, opt), 'gbd:goal:check');
        end

        function testRunForTheGoalOfTheInputs(tc)
            % the goal is an input: the run gives its best design as the design of the app, and
            % the lightest design without it, bit for bit
            S = designCase('M4', 'search').params;
            plain = gbd.run(S);
            tc.verifyEmpty(plain.goal);
            S.objective = 'efficiency';
            res = gbd.run(S);
            tc.assertTrue(res.ok, res.message_en);
            tc.verifyEqual(res.goal.goal.id, 'efficiency');
            tc.verifyEqual(res.mode, 'chosen');
            % the run also weighs the drawn parts of the design it shows; the search has its estimate
            L = res.R.best;
            [m, weighed] = gbd.arch.massOf(L);
            tc.verifyTrue(weighed);
            tc.verifyEqual(m, L.mass.total, 'RelTol', 0.004);
            L.mass = rmfield(L.mass, 'drawn');
            tc.verifyEqual(L, res.goal.designs(1).L, 'RelTol', 1e-12);
            a = gbd.goal.measures(res, {'efficiency'});
            b = gbd.goal.measures(plain, {'efficiency'});
            tc.verifyLessThan(a.efficiency.value, b.efficiency.value);
            verifyGuide(tc, res.trace);
            verifyTraceTexts(tc, res.trace);
            S.objective = 'min_mass';
            S.goal_eta_min_pct = 99.99;
            res = gbd.run(S);
            tc.verifyFalse(res.ok);
            verifySays(tc, res.message, {'tasarım bulunamadı'});
        end

        function testEveryMassStepOfTheMarginGetsADesign(tc, every)
            % the tooth sets not opened yet promise more than their designs keep: opening them must not
            % take all the work of a mass step, as then the only design lies far beyond the allowance.
            % Nor is an answer worse than a design the run knows without a search for the margin: one
            % nearly as light as the lightest that stands the checks of a goal
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, every);
            reg.set('architecture', 'auto');
            reg.set('objective', 'margin');
            res = gbd.run(reg);
            tc.assertTrue(res.ok, res.message_en);
            F = res.goal;
            low = F.reference;
            tell = @(m) sprintf('%.4f (%s)', m.value, m.items(1).name_en);
            fprintf('GoalSearchTest: %s, margin of the lightest %.2f kg %s, work %.0f, sized %d\n', ...
                every, low.mass, tell(low.M.margin), F.counts.work, F.counts.sized);
            for d = F.designs
                fprintf('GoalSearchTest: %s, %s %s %.2f kg, margin %s, stand-in %d\n', every, ...
                    strjoin(d.roles, ' '), d.arch, d.mass, tell(d.M.margin), d.stand_in);
            end
            tc.verifyFalse(F.designs(1).stand_in);
            [~, order] = sort([F.steps.pct]);
            before = -Inf;
            for s = F.steps(order)
                at = sprintf('%s, %g %%', every, s.pct);
                tc.assertFalse(isnan(s.value), at);
                tc.verifyLessThanOrEqual(s.mass, (1 + s.pct / 100) * low.mass * (1 + 1e-9), at);
                tc.verifyGreaterThanOrEqual(s.value, before, at);
                tc.verifyGreaterThan(s.value, low.M.margin.value, at);
                before = s.value;
            end
            [~, o] = gbd.goal.quickCheck(gbd.run(res.params, 'Choice', low.choice), struct());
            for d = res.near.designs(~[res.near.designs.extra])
                own = gbd.run(res.params, 'Choice', d.choice);
                [mass, value] = deal(own.R.best.mass.total, gbd.goal.measures(own, {'margin'}).margin.value);
                for s = F.steps([F.steps.value] < value * (1 - 1e-9) ...
                        & mass <= (1 + [F.steps.pct] / 100) * low.mass)
                    tc.verifyFalse(o.fast(own, 0), sprintf('%s, %g %%: %s has %.4f against %.4f', ...
                        every, s.pct, d.name, value, s.value));
                end
            end
        end

        function testCostIsBestFoundAndSaysWhatItLeavesOut(tc)
            % a few sets of one arrangement: the same as every one tried, in the lines with a price
            res = designCase('M4', 'search');
            keep = @(c, X) few(X, [], 3);
            q = gbd.goal.spec(res.params, 'goal', 'cost', 'mass_pct', Inf);
            F = gbd.goal.search(res, q, struct('keep', keep, 'widths', 0.8, 'steps', [], 'others', false, 'budget', 900));
            [best, n] = everything(res, q, keep, 0.8);
            tc.verifyGreaterThan(n, 3);
            tc.assertNotEmpty(F.designs);
            tc.verifyTrue(F.proven);        % every design was measured
            tc.verifyEqual(min([F.designs(1).value]), best, 'RelTol', 1e-9);
            M = F.designs(1).M.cost;
            tc.verifyNotEmpty(M.note_tr);
            tc.verifySubstring(M.note_tr, gbd.ui.str('goal_cost_material', 'tr'));
            tc.verifyEqual(sum([M.items.value]), M.value, 'RelTol', 1e-12);
            % without the work to measure it is the best found, and says so
            F = gbd.goal.search(res, q, struct('widths', 0.8, 'steps', [], 'others', false, 'budget', 0.1));
            tc.verifyFalse(F.proven);
        end

        function testCheapestIsFoundWhereMostShaftsBend(tc)
            % nearly every tooth set of M3 bends its shafts too much, and its lightest design
            % costs far less than any of M1: the search for the cheapest must reach it. The cost to
            % compare with is that of the M3 design of the run. A search of M3 for another goal
            % gives none: within its work it finds no M3 design better than the reference, M1
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'ct7_9');
            reg.set('architecture', 'auto');
            res = gbd.run(reg);
            low = gbd.goal.lightest(res);
            [~, o] = gbd.goal.quickCheck(low.r, struct());
            o.reference = low;
            cheap = gbd.goal.search(res, gbd.goal.spec(res.params, 'goal', 'cost'), o);
            c = res.candidates(strcmp({res.candidates.code}, 'M3'));
            other = gbd.goal.measures(gbd.goal.asResult(res.params, 'M3', c.R.in, c.R.best, []), {'cost'});
            of = other.cost.value;
            tc.verifyLessThan(of, 0.8 * cheap.reference.value);
            tc.verifyLessThanOrEqual(cheap.designs(1).value, 1.02 * of);
        end

        function testMinutesWithoutOil(tc)
            % the condition is checked as soon as the calculation is there, and never passed over
            % in silence before
            res = designCase('M4', 'search');
            d = gbd.goal.dryRun(res, 50);
            F = gbd.goal.search(res, gbd.goal.spec(res.params, 'goal', 'mass', 'dry_min', 2, 'dry_pct', 50), ...
                struct('steps', [], 'others', false));
            if ~d.known
                tc.verifyEqual(F.unchecked, {'dry_min'});
                tc.verifyTrue(all(isnan(d.minutes)));
                return
            end
            tc.verifyEmpty(F.unchecked);
            tc.verifyLessThanOrEqual(d.minutes(1), d.minutes(2));
            tc.verifyLessThanOrEqual(d.minutes(2), d.minutes(3));
            tc.verifyNotEmpty(d.why_tr);
            tc.verifyEqual(d.pct, 50);
            for k = 1:numel(F.designs)
                tc.verifyEqual(F.designs(k).dry.pct, 50);
                tc.verifyTrue(F.designs(k).is_reference || F.designs(k).dry.minutes(1) >= 2);
            end
        end

        function testBadOptions(tc)
            res = designCase('M4', 'search');
            q = gbd.goal.spec(res.params, 'goal', 'mass');
            tc.verifyError(@() gbd.goal.search(res, q, struct('speed', 1)), 'gbd:goal:option');
            tc.verifyError(@() gbd.goal.catalog('beauty'), 'gbd:goal:unknown');
            own = gbd.run(res.params, 'Choice', gbd.arch.choice(res, res.R.best, ''));
            tc.verifyError(@() gbd.goal.search(own, q), 'gbd:goal:base');
        end
    end
end

function keep = few(X, N, n)
% n tooth sets spread over the space, those with the planet count N alone when it has planets.
keep = true(size(X.P, 1), 1);
if ~isempty(N) && ~isempty(X.N)
    keep = all(X.N == N, 2);
end
k = find(keep);
k = k(unique(round(linspace(1, numel(k), n))));
keep = false(size(keep));
keep(k) = true;
end

function [best, n, mass] = everything(res, q, keep, widths)
% The best value over every design of the space, each built, its shafts sized, and measured. Sizing
% can make a design lighter, so only the sized mass is held against the limit. A design that fails a
% condition of the sizing does not count while the design of the run fulfils all of them.
g = gbd.goal.catalog(q.goal);
limit = (1 + q.mass_pct / 100) * res.R.best.mass.total;
[best, mass, n] = deal(Inf, NaN, 0);
for r = everySized(res, keep, widths)
    m = r{1}.R.best.mass.total;
    if m > limit || res.R.sized.holds && ~r{1}.holds
        continue
    end
    v = g.sense * gbd.goal.measures(r{1}, {q.goal}).(q.goal).value;
    n = n + 1;
    if v < best
        [best, mass] = deal(v, m);
    end
end
best = g.sense * best;
end

function D = everySized(res, keep, widths)
% Every design of the tooth sets that keep leaves, with its shafts sized. The goals share them.
persistent known
if isempty(known)
    known = containers.Map();
end
c = res.catalog(strcmp({res.catalog.code}, res.arch));
X = c.space(res.params);
sets = reshape(find(keep(res.arch, X)), 1, []);
key = jsonencode({res.arch, sets, widths, res.params});
if isKey(known, key)
    D = known(key);
    return
end
D = cell(1, 0);
for k = sets
    t = X.teeth(k);
    p = c.points(X.in, t);
    V = cell(1, numel(p));
    for j = 1:numel(p)
        V{j} = struct('s', {}, 'v', {});
        for psi = widths
            for m = X.in.modules
                v = struct('mn', m, 'psi', psi, 'KHb', X.in.f.KHb);
                s = gbd.arch.stage.variant(p(j).t, p(j).T, p(j).n, X.in, v, p(j).n_lo);
                if ~isempty(s)
                    V{j}(end + 1) = struct('s', s, 'v', v);
                end
            end
        end
    end
    if numel(p) == 1
        V{2} = struct('s', {[]}, 'v', {[]});
    end
    for a = V{1}
        for b = V{2}
            s = {a.s, b.s};
            L = c.build(X.in, t, s(1:numel(p)), res.params.offset_min_mm);
            if ~isempty(L) && ~any(L.key.v > L.key.v_max) && ~(L.key.offset < res.params.offset_min_mm)
                [r, sized] = gbd.size.candidate(res.arch, res.params, X.in, L, [a.v, b.v]);
                r.holds = sized.holds;
                D{end + 1} = r; %#ok<AGROW>
            end
        end
    end
end
known(key) = D;
end

function verifyBestSoFar(tc, F, low, ends)
% The rules for a search that may have ended early: ends is what ended it, 'stopped' or 'time'.
least = low.r.R.best.mass.total;
tc.assertNotEmpty(F.designs);
for s = F.steps
    role = sprintf('step_%g', s.pct);
    if isinf(s.pct)
        role = 'step_free';
    end
    if ~s.searched
        tc.verifyFalse(s.proven);
        tc.verifyEqual([s.value, s.mass, s.design], [NaN NaN 0]);
        tc.verifyFalse(any(strcmp([F.designs.roles], role)), role);
        continue
    end
    tc.verifyLessThanOrEqual(s.mass, (1 + s.pct / 100) * least * (1 + 1e-9), role);
    [value, mass] = deal([F.designs.value, F.reference.value], [F.designs.mass, F.reference.mass]);
    fits = mass <= (1 + s.pct / 100) * least * (1 + 1e-12);     % no design shown is better and light enough
    tc.verifyLessThanOrEqual(s.value, min(value(fits)) * (1 + 1e-12), role);
end
tc.verifyEqual(any(strcmp([F.designs.roles], 'best')), F.steps([F.steps.pct] == F.q.mass_pct).searched);
for d = F.designs
    for lang = {'tr', 'en'}
        if d.proven
            tc.verifyEmpty(d.X.(['state_' lang{1}]));
        else
            text = regexprep(regexptranslate('escape', gbd.ui.str(['goal_so_far_' ends], lang{1})), '%s', '[\\d.,]+');
            tc.verifyMatches(d.X.(['state_' lang{1}]), ['^' text '$']);
        end
        tc.verifyTrue(startsWith(d.X.(['why_' lang{1}]), d.X.(['state_' lang{1}])));
    end
end
end
