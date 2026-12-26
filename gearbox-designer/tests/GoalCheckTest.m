classdef GoalCheckTest < matlab.unittest.TestCase
%GOALCHECKTEST The full check as a condition of the search for a goal (gbd.goal.quickCheck).

    methods (Test)
        function testWhatTheLightestFailsRefusesNothing(tc)
            % the lightest design fails two criteria: they are open and never asked again. Nor is the
            % speed in the oil lines, which a larger pipe cures whatever the gears are
            asked = {};
            check = @stub;
            [open, o] = gbd.goal.quickCheck('lightest', struct('x', 1), check);
            tc.verifyEqual({open.id}, {'bolts', 'splines'});
            tc.verifyEqual([open.value], [80 160]);
            tc.verifyEqual([open.limit], [100 120]);
            tc.verifyEqual(open(1).part_tr, 'flanş');
            tc.verifyTrue(o.passes);
            tc.verifyEqual(o.open, open);
            tc.verifyEqual(o.limits, struct('x', 1));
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
                fails(row('shaft_deflection', 0.02, 'max', true), {'shaft_deflection', 0.03})));
            tc.verifyEqual({open.id}, {'shaft_deflection'});
            tc.verifyTrue(o.fast([], 1));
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
