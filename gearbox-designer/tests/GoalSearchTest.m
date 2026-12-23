classdef GoalSearchTest < matlab.unittest.TestCase
%GOALSEARCHTEST The search finds the best design for a goal, and proves it where it says so.
%   On narrow spaces every design is built and measured one by one and the best taken; the
%   search has to give the same. The examples of the plan's independent review stand here too:
%   a goal or a face load factor that asks for a module far above the smallest one, and
%   measures that do not add up from stage to stage.

    properties (TestParameter)
        narrow = struct('M1', {{'M1', 3}}, 'M4', {{'M4', 4}}, 'M0', {{'M0', []}}, 'M3', {{'M3', []}}, 'M2', {{'M2', 3}})
        goal = {'mass', 'efficiency', 'size', 'margin', 'overhaul'}
    end

    methods (Test)
        function testSameAsTryingEverything(tc, narrow, goal)
            % a few tooth sets with every module and width: the same value as the best of all
            [code, N] = narrow{:};
            res = designCase(code);
            keep = @(c, X) few(X, N, 8 - 6 * (size(X.P, 2) > 1));
            widths = [0.7 1.0];
            q = gbd.goal.spec(res.params, 'goal', goal, 'mass_pct', 60);
            F = gbd.goal.search(res, q, struct('keep', keep, 'widths', widths, 'steps', [], 'others', false, 'budget', 600));
            [best, n, mass] = everything(res, q, keep, widths);
            tc.verifyGreaterThan(n, 20, code);
            tc.assertNotEmpty(F.designs, code);
            at = sprintf('%s %s: %d designs', code, goal, n);
            tc.verifyEqual(F.designs(1).value, best, 'RelTol', 1e-9, at);
            tc.verifyLessThanOrEqual(F.designs(1).mass, 1.6 * res.R.best.mass.total * (1 + 1e-9), at);
            tc.verifyLessThanOrEqual(mass, 1.6 * res.R.best.mass.total * (1 + 1e-9));
            tc.verifyTrue(F.proven, at);
        end

        function testWholeSpaceOfOneArrangement(tc)
            % all tooth sets of M4 with three widths, for the mass: as every design tried
            res = designCase('M4');
            q = gbd.goal.spec(res.params, 'goal', 'mass');
            widths = [0.6 0.8 1.0];
            F = gbd.goal.search(res, q, struct('widths', widths, 'steps', [], 'others', false));
            best = everything(res, q, @(c, X) true(size(X.P, 1), 1), widths);
            tc.verifyTrue(F.proven);
            tc.verifyEqual(F.designs(1).value, best, 'RelTol', 1e-9);
            % at the width of the ordinary search its lightest design comes back
            F = gbd.goal.search(res, q, struct('widths', 0.8, 'steps', [], 'others', false));
            least = min(arrayfun(@(L) L.mass.total, res.R.designs));
            tc.verifyEqual(F.designs(1).value, least, 'RelTol', 1e-9);
        end

        function testLargeModuleIsNotCutOff(tc)
            % the strongest design within the mass allowance, and a high face load factor, take
            % modules far above the smallest that passes: no window hides them
            res = designCase('M4');
            q = gbd.goal.spec(res.params, 'goal', 'margin', 'mass_pct', Inf);
            F = gbd.goal.search(res, q, struct('steps', [], 'others', false));
            tc.verifyEqual(F.designs(1).stage.mn, max(res.R.in.modules));
            tc.verifyGreaterThan(F.designs(1).value, 2);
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
            tc.verifyEqual(own.R.best, hard.designs(1).L, 'RelTol', 1e-12);
        end

        function testStopsAtTheBudgetAndSaysSo(tc)
            res = designCase('M1');
            clock = tic;
            F = gbd.goal.search(res, gbd.goal.spec(res.params, 'goal', 'overhaul'), struct('budget', 15));
            tc.verifyLessThan(toc(clock), 60);
            tc.verifyFalse(F.proven);
            tc.assertNotEmpty(F.designs);
            tc.verifyGreaterThanOrEqual(F.bound_left, F.designs(1).value);
        end

        function testStopKeepsWhatWasFound(tc)
            % stopped at once: the lightest design, with its choice, and nothing thrown
            res = designCase('M4');
            q = gbd.goal.spec(res.params, 'goal', 'efficiency', 'dry_min', 30);
            F = gbd.goal.search(res, q, struct('Stop', @() true));
            tc.verifyTrue(F.stopped);
            tc.verifyFalse(F.proven);
            tc.verifyTrue(F.designs(1).is_reference);
            tc.verifyEqual(F.unchecked, {'dry_min'});
            own = gbd.run(res.params, 'Choice', F.reference.choice);
            tc.verifyEqual(own.R.best, res.R.best, 'RelTol', 1e-12);
        end

        function testConditionsAreKept(tc)
            % each condition holds in every design shown; one no design keeps gives none, with
            % the nearest and what to do in words
            res = designCase('M4');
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
            res = designCase('M0');
            q = gbd.goal.spec(res.params, 'goal', 'mass');
            F = gbd.goal.search(res, q, struct('steps', [], 'others', false));
            tc.verifyTrue(F.proven);
            for l = F.log
                tc.verifyLessThanOrEqual(l.bound, F.designs(1).value * (1 + 1e-9));
                tc.verifyNotEmpty(l.cause);
            end
            tc.verifyTrue(issorted([F.log.bound]));
        end

        function testDesignsAreDistinctAndExplained(tc)
            res = designCase('M1');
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
            % the steps rise in mass and do not get worse
            v = [F.steps.value];
            tc.verifyTrue(issorted(-v) || max(diff(v)) <= 1e-9);
            tc.verifyLessThanOrEqual([F.steps.mass], (1 + [F.steps.pct] / 100) * res.R.best.mass.total * (1 + 1e-9));
        end

        function testReasonsNameTheTwoLargestCauses(tc)
            res = designCase('M4');
            F = gbd.goal.search(res, gbd.goal.spec(res.params, 'goal', 'efficiency'));
            d = F.designs(1);
            c = d.X.causes;
            a = [d.M.efficiency.items.value] - [F.reference.M.efficiency.items.value];
            tc.verifyEqual([c.change], sort(a(a < 0)), 'AbsTol', 1e-12);
            tc.verifySubstring(d.X.why_tr, c(1).name_tr);
            tc.verifySubstring(d.X.why_en, c(1).name_en);
        end

        function testMixOfOneGoalIsThatGoal(tc)
            res = designCase('M4');
            opt = struct('steps', [], 'others', false);
            for g = {'mass', 'efficiency', 'margin'}
                a = gbd.goal.search(res, gbd.goal.spec(res.params, 'goal', g{1}), opt);
                q = gbd.goal.spec(res.params, 'goal', 'mix', 'weights', struct(g{1}, 3));
                b = gbd.goal.search(res, q, opt);
                tc.verifyEqual(b.designs(1).M.(g{1}).value, a.designs(1).value, 'RelTol', 1e-9, g{1});
            end
        end

        function testChecksEliminateAndCost(tc)
            % the two checks of the full audit as stand-ins: one refuses the lightest design, one
            % adds 2 kg; the best is then the best of what they leave, and a check may not better
            res = designCase('M4');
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
            S = designCase('M4').params;
            plain = gbd.run(S);
            tc.verifyEmpty(plain.goal);
            S.objective = 'efficiency';
            res = gbd.run(S);
            tc.assertTrue(res.ok, res.message_en);
            tc.verifyEqual(res.goal.goal.id, 'efficiency');
            tc.verifyEqual(res.mode, 'chosen');
            tc.verifyEqual(res.R.best, res.goal.designs(1).L, 'RelTol', 1e-12);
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

        function testBadOptions(tc)
            res = designCase('M4');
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
% The best value over every design of the space, each built and measured.
c = res.catalog(strcmp({res.catalog.code}, res.arch));
X = c.space(res.params);
g = gbd.goal.catalog(q.goal);
limit = (1 + q.mass_pct / 100) * res.R.best.mass.total;
[best, mass, n] = deal(Inf, NaN, 0);
for k = reshape(find(keep(res.arch, X)), 1, [])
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
            L = c.build(X.in, t, s(1:numel(p)), NaN);
            if isempty(L) || any(L.key.v > L.key.v_max) || L.mass.total > limit
                continue
            end
            st = [a.v, b.v];
            M = gbd.goal.measures(gbd.goal.asResult(res.params, res.arch, X.in, L, st), {q.goal});
            n = n + 1;
            v = g.sense * M.(q.goal).value;
            if v < best
                [best, mass] = deal(v, L.mass.total);
            end
        end
    end
end
best = g.sense * best;
end
