classdef GoalCheckTest < matlab.unittest.TestCase
%GOALCHECKTEST The full check as a condition of the search for a goal (gbd.goal.quickCheck).

    methods (Test)
        function testWhatTheLightestFailsRefusesNothing(tc)
            % the lightest design fails two criteria: they are open and never asked again. Nor is the
            % speed in the oil lines, which a larger pipe cures whatever the gears are
            asked = {};
            check = @stub;
            [open, o] = gbd.goal.quickCheck('lightest', struct('x', 1), check, @holding);
            tc.verifyEqual({open.id}, {'bolts', 'splines'});
            tc.verifyEqual([open.value], [80 160]);
            tc.verifyEqual([open.limit], [100 120]);
            tc.verifyEqual(open(1).part_tr, 'flanş');
            tc.verifyTrue(o.passes);
            tc.verifyEmpty(o.fault);
            tc.verifyEqual(o.open, open);
            tc.verifyEqual(o.limits, struct('x', 1));
            tc.verifyEqual(o.kind, 'app');              % what the search counts for it (gbd.goal.work)
            tc.verifyTrue(ismember('shaft_deflection', o.quick) && ~ismember('oil_cooler', o.quick));
            tc.verifyEqual(asked{1}, struct('tier', 'fast', 'limits', struct('x', 1)));

            % a design that meets the others passes with the value it came with
            [ok, value, why] = o.fast('good', 3.5);
            tc.verifyTrue(ok);
            tc.verifyEqual(value, 3.5);
            tc.verifyEmpty(why);
            tc.verifyEqual(asked{2}.only, {'shaft_deflection'});     % quick, without the parts
            tc.verifyEqual(asked{3}.only, {'case_depth', 'oil_cooler'});
            tc.verifyTrue(asked{2}.stop && asked{3}.stop);

            % one that fails two is refused for the one it misses by more
            [ok, ~, why] = o.fast('bad', 3.5);
            tc.verifyFalse(ok);
            tc.verifyEqual(why, struct('cause', 'oil_cooler', 'value', 30, 'limit', 20));

            % what refused the last design is asked first, alone; one that fails a quick criterion
            % is not asked for the others
            n = numel(asked);
            [ok, ~, why] = o.fast('bent', 3.5);
            tc.verifyFalse(ok);
            tc.verifyEqual(why.cause, 'shaft_deflection');
            tc.verifyEqual(cellfun(@(x) x.only, asked(n + 1:end), 'UniformOutput', false), {{'oil_cooler'}, {'shaft_deflection'}});
            n = numel(asked);
            tc.verifyTrue(o.fast('good', 3.5));
            tc.verifyEqual(cellfun(@(x) x.only, asked(n + 1:end), 'UniformOutput', false), ...
                {{'shaft_deflection'}, {'case_depth', 'oil_cooler'}});

            function A = stub(r, opt)
                asked{end + 1} = opt;
                A.rows = [row('bolts', 100, 'min', true), row('case_depth', 0.6, 'min', true), row('bearing_places', 0, 'min', false), ...
                    row('splines', 120, 'max', true), row('shaft_deflection', 0.02, 'max', true), row('oil_cooler', 20, 'max', true), ...
                    row('oil_lines', 1.5, 'max', true)];
                switch r
                    case 'lightest'
                        A.rows = fails(A.rows, {'bolts', 80; 'splines', 160; 'bearing_places', -1});
                    case 'bent'
                        A.rows = fails(A.rows, {'case_depth', 0.5; 'shaft_deflection', 0.03});
                    case 'bad'
                        A.rows = fails(A.rows, {'case_depth', 0.5; 'oil_cooler', 30; 'bearing_places', -1});
                end
                if isfield(opt, 'only')
                    A.rows = A.rows(ismember({A.rows.id}, opt.only));
                end
            end
        end

        function testALightestThatBendsTooMuchRefusesNothing(tc)
            [open, o] = gbd.goal.quickCheck([], struct(), @(r, opt) struct('rows', ...
                fails(row('shaft_deflection', 0.02, 'max', true), {'shaft_deflection', 0.03})), @holding);
            tc.verifyEqual({open.id}, {'shaft_deflection'});
            tc.verifyTrue(o.fast([], 1));
        end

        function testWhatTheTeethDecideIsAskedOfEveryDesign(tc)
            % the lightest design does not hold when it is warm: that is no reason to let another one pass
            limits = {'bolts', 100, 'min'; 'flank_fracture', 0.8, 'max'; 'bearing_life', 8000, 'min'};
            values = struct('lightest', {{'bolts', 80; 'flank_fracture', 0.861; 'bearing_life', 4167}}, 'hot', {{'bolts', 80}}, ...
                'brittle', {{'bolts', 80; 'flank_fracture', 0.9}}, 'good', {{'bolts', 80}});
            page = 'calc.planetary';        % the life is that of a planet bearing
            [open, o] = gbd.goal.quickCheck('lightest', struct(), @check, @lasts);
            tc.verifyEqual({open.id}, {'bolts'});
            tc.verifyFalse(o.passes);
            tc.verifyEqual(o.fault, struct('cause', 'planet_life', 'value', 4167, 'limit', 8000));
            [ok, ~, why] = o.fast('brittle', 2);
            tc.verifyFalse(ok);
            tc.verifyEqual(why.cause, 'flank_fracture');
            for again = 1:2                 % the second time it is asked first
                [ok, value, why] = o.fast('hot', 2);
                tc.verifyFalse(ok);
                tc.verifyEqual({value, why.cause}, {2, 'planet_life'});
            end
            tc.verifyTrue(o.fast('good', 2));

            % one whose planet bearings last and whose teeth do not
            values.lightest(3, :) = [];
            [open, o] = gbd.goal.quickCheck('lightest', struct(), @check, @holding);
            tc.verifyEqual({open.id}, {'bolts'});
            tc.verifyFalse(o.passes);
            tc.verifyEqual(o.fault, struct('cause', 'flank_fracture', 'value', 0.861, 'limit', 0.8));

            % a bearing of a shaft that is too short-lived stays open: a larger one cures it
            values.lightest = {'bearing_life', 4167};
            page = 'calc.bearing';
            [open, o] = gbd.goal.quickCheck('lightest', struct(), @check, @holding);
            tc.verifyEqual({open.id}, {'bearing_life'});
            tc.verifyTrue(o.passes);

            function A = check(r, opt)
                rows = cellfun(@(id, x, sense) row(id, x, sense, true), limits(:, 1), limits(:, 2), limits(:, 3));
                rows(3).tool = page;
                A.rows = fails(reshape(rows, 1, []), values.(r));
                if isfield(opt, 'only')
                    A.rows = A.rows(ismember({A.rows.id}, opt.only));
                end
            end

            function [ok, value, why] = lasts(r, value, ~)
                ok = ~any(strcmp(r, {'lightest', 'hot'}));
                why = [];
                if ~ok
                    why = struct('cause', 'planet_life', 'value', 4167, 'limit', 8000);
                end
            end
        end

        function testTheTextOfALightestDesignThatDoesNotHold(tc)
            F = goalSample(designCase('M1'));
            d = F.reference;
            q = gbd.goal.spec(struct(), 'goal', 'size');
            X = gbd.goal.explain(d, d, q, [], false, 120, struct('cause', 'planet_life', 'value', 4167, 'limit', 8000));
            why = gbd.calc.shared.say('size_out_planet_life', gbd.calc.shared.short(4167, 8000), gbd.calc.shared.short(8000));
            tc.verifySubstring(X.why_tr, why{1});
            tc.verifySubstring(X.why_en, why{2});
            tc.verifySubstring(X.why_en, 'So it cannot be the answer to the goal');
            X = gbd.goal.explain(d, d, q, [], false, 120, struct('cause', 'flank_fracture', 'value', 0.861, 'limit', 0.8));
            tc.verifySubstring(X.why_en, 'It does not meet this condition: The teeth do not break from below the hardened layer.');
            X = gbd.goal.explain(d, d, q);
            tc.verifySubstring(X.why_en, 'the lightest design that meets the strength conditions');
        end

        function testTheMessageSaysWhatStoppedTheDesigns(tc)
            % no design of the space holds when it is warm: how many failed, and the most frequent reason
            F = goalSample(designCase('M1'));
            F.q = gbd.goal.spec(struct(), 'goal', 'size');
            [F.designs, F.beyond, F.proven] = deal([], [], true);
            F.floor = struct('D_max', NaN, 'L_max', NaN, 'eta_min', NaN);
            F.log = repmat(F.log, 1, 3);
            [F.log.cause] = deal('planet_life', 'flank_fracture', 'planet_life');
            [tr, en] = gbd.goal.noDesign(F);
            tc.verifySubstring(tr, sprintf(gbd.ui.str('goal_none_checks', 'tr'), '3', gbd.ui.str('goalpage_cause_planet_life', 'tr')));
            tc.verifySubstring(en, sprintf(gbd.ui.str('goal_none_checks', 'en'), '3', gbd.ui.str('goalpage_cause_planet_life', 'en')));
        end

        function testTheSearchKnowsHowWarmThePlanetsGet(tc)
            % nothing changes where the planet bearings last; else the search gets their temperatures
            res = gbd.size.withRunning(designCase('M1'));
            tc.verifyEqual(gbd.goal.warmSpace(res.params, res), res.params);
            tc.verifyEmpty(gbd.size.warmPlanets(res));
            hot = cellfun(@isempty, {res.R.sized.running.class});
            for k = find(hot)
                res.R.sized.running(k).T = res.R.sized.running(k).T + 60;
                res.R.sized.brg_oil.(res.R.sized.running(k).key) = 2;
            end
            p = gbd.size.warmPlanets(res);
            tc.verifyEqual(p.T_C, ceil(max(vertcat(res.R.sized.running(hot).T), [], 1)));
            tc.verifyGreaterThan(p.tight_K, 0);
            S = res.params;
            S.least_bore = struct('arch', 'M1', 'planets', p);
            in = gbd.size.hotPlanets(struct('roller', struct('T_C', 100)), S, 'M1');
            tc.verifyEqual(in.roller, struct('T_C', p.T_C, 'tight_K', p.tight_K));
        end

        function testTheAnswerToAGoalHoldsWhenItIsWarm(tc)
            % CT7-9, the smallest diameter. The planet bearings of the smallest designs reach about 5,200 h of
            % the 8,000 h asked at their temperatures. None of them is offered, and neither is the lightest.
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'ct7_9');
            reg.set('objective', 'size');
            res = gbd.run(reg);
            tc.assertTrue(res.ok, res.message_en);
            F = res.goal;
            first = [F.designs.is_reference];
            tc.assertEqual(find(~first, 1), 1);
            for d = F.designs(~first)
                [ok, ~, why] = gbd.size.lasts(gbd.goal.asResult(res.params, d.arch, d.in, d.L, d.stage), 0, false);
                tc.verifyTrue(ok, jsonencode(why));
            end
            tc.verifySubstring(F.designs(first).X.why_en, 'So it cannot be the answer to the goal');
            % the full check has one row for the bearing lives, that of the worst bearing. The search asks for the
            % planet bearings: only the life of another one, as of the input shaft, is named as not asked for
            life = F.open(strcmp({F.open.id}, 'bearing_life'));
            worst = gbd.audit.run(low(res), struct('tier', 'fast', 'only', {{'bearing_life'}})).rows;
            other = strcmp({worst.state}, 'fail') & ~strcmp({worst.tool}, 'calc.planetary');
            tc.verifyEqual({life.part_en}, {worst(other).part_en});
            shown = gbd.size.settle(res);
            P = gbd.size.planetLives(shown);
            L = vertcat(P.life);
            tc.verifyGreaterThanOrEqual(L(:, 1), L(:, 2));
            % and so do the bearings of its shafts, chosen again for its temperatures: none fails, and the mass
            % they add stands in the result
            now = gbd.audit.run(shown, struct('tier', 'fast', 'only', {{'bearing_life', 'bearing_choice'}})).rows;
            tc.verifyFalse(any(strcmp({now.state}, 'fail')), jsonencode(now(strcmp({now.state}, 'fail'))));
            k = strcmp({now.id}, 'bearing_life');
            tc.verifyGreaterThanOrEqual([now(k).value], [now(k).limit]);
            m = [shown.R.sized.searched, gbd.arch.massOf(shown.R.best)];
            tc.verifyEqual(m(1), gbd.arch.massOf(res.R.best), 'RelTol', 1e-12);
            fprintf('GoalCheckTest: ct7_9, size: %.1f kg in the search, %.1f kg with its bearings (%+.1f %%), shortest life %.0f h\n', ...
                m, 100 * (m(2) / m(1) - 1), min([now(k).value]));
        end

        function testTheDesignOfAGoalMeetsWhatTheLightestMeets(tc)
            % the example, for the smallest loss: the full check of the design that is shown
            % finds nothing that the lightest design does not fail too, but a pipe that is too thin
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'study_t700');
            reg.set('architecture', 'auto');
            reg.set('objective', 'efficiency');
            res = gbd.run(reg);
            tc.assertTrue(res.ok, res.message);
            F = res.goal;
            opt = struct('tier', 'fast');       % F.open is empty when the lightest design fails nothing
            for d = {res, low(res)}             % as the app shows them: for their running temperatures
                A = gbd.audit.run(gbd.size.settle(d{1}), opt);
                bad = A.rows([A.rows.blocking] & strcmp({A.rows.state}, 'fail'));
                tc.verifyEmpty(setdiff({bad.id}, [{F.open.id}, {'oil_lines'}]), strjoin({bad.id}));
            end
            tc.verifyEqual(sort({bad.id}), sort({F.open.id}));      % of the lightest: all of them
            tc.verifyGreaterThan(F.counts.sized, 0);
            k = strcmp({F.log.cause}, 'shaft_deflection');
            tc.verifyFalse(any(k));         % the shafts of each design are sized for it before the check
        end

        function testOwnLimitsReachTheSearch(tc)
            % the search checks its designs with the limit of the user, and the script of the run
            % holds that limit
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'study_t700');
            reg.set('architecture', 'auto');
            reg.set('objective', 'efficiency');
            own = struct('shaft_deflection', struct('value', 0.5, 'source', 'deneme'));
            res = gbd.run(reg, 'Limits', own);
            tc.assertTrue(res.ok, res.message);
            tc.verifyEqual(res.goal.limits, own);
            tc.verifyFalse(any(strcmp({res.goal.log.cause}, 'shaft_deflection')));
            file = [tempname '.m'];
            tc.addTeardown(@() delete(file));
            gbd.report.writeScript(res, file);
            tc.verifySubstring(fileread(file), ...
                'res = gbd.run(S, ''Limits'', struct(''shaft_deflection'', struct(''value'', 0.5, ''source'', ''deneme'')));');
        end
    end
end

function r = low(res)
% The lightest design of a run for a goal, as a result.
r = gbd.run(res.params, 'Choice', res.goal.reference.choice);
end

function [ok, value, why] = holding(~, value, ~)
% In place of gbd.size.lasts: the teeth and the planet bearings hold.
[ok, why] = deal(true, []);
end

function r = row(id, limit, sense, blocking)
k = struct('id', id, 'group', 'joint', 'name_tr', id, 'name_en', id, 'blocking', blocking, 'tier', 'fast', 'limit', limit, ...
    'unit', 'N', 'sense', sense);
r = gbd.audit.row(k);
[r.state, r.value, r.margin, r.part_tr, r.part_en] = deal('pass', limit, 0, 'flanş', 'flange');
end

function rows = fails(rows, what)
for w = what.'
    j = strcmp({rows.id}, w{1});
    [rows(j).state, rows(j).value] = deal('fail', w{2});
    rows(j).margin = -abs(w{2} / rows(j).limit - 1);
end
end
