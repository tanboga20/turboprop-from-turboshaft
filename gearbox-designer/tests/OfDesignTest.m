classdef OfDesignTest < matlab.unittest.TestCase
    % What the settling calculated is taken again for exactly the same design and for no other.

    properties
        Calls = 0
    end

    methods (Test)
        function testTheSameDesignIsCalculatedOnce(tc)
            res = design();
            tc.verifyEqual(asked(tc, res), 5);
            % the lists of the search, the trace and the goal say nothing of the design
            res.candidates = struct('code', 'M2');
            res.trace = struct('id', 'layout.heat');
            res.goal = 3;
            res.R.designs = 1:7;
            tc.verifyEqual(asked(tc, res), 5);
            tc.verifyEqual(tc.Calls, 1);
        end

        function testEveryOtherDesignIsCalculatedAnew(tc)
            res = design();
            asked(tc, res);
            changed = {'params', struct('L10', 6000); 'arch', 'M2'; 'agb', struct('found', true); ...
                'something_new', 1; 'R', setfield(res.R, 'best', 6); ...
                'R', setfield(res.R, 'sized', struct('running', 90)); 'R', setfield(res.R, 'in', struct('P', 2))};
            for k = 1:size(changed, 1)
                other = res;
                other.(changed{k, 1}) = changed{k, 2};
                before = tc.Calls;
                asked(tc, other);
                tc.verifyEqual(tc.Calls, before + 1, sprintf('%s, %d', changed{k, 1}, k));
            end
            before = tc.Calls;
            gbd.calc.shared.ofDesign('of_design_test', res, @(r) counted(tc, r), 'all');
            tc.verifyEqual(tc.Calls, before + 1, 'another question about the same design');
        end
    end

    methods (Access = private)
        function x = asked(tc, res)
            x = gbd.calc.shared.ofDesign('of_design_test', res, @(r) counted(tc, r));
        end

        function x = counted(tc, res)
            tc.Calls = tc.Calls + 1;
            x = res.R.best;
        end
    end
end

function res = design()
% A result of its own for each test: what an earlier test kept is not found.
persistent n
n = sum([n, 1]);
res = struct('ok', true, 'arch', 'M1', 'params', struct('L10', 12000, 'n', n), 'trace', [], 'candidates', [], ...
    'goal', [], 'R', struct('best', 5, 'in', struct('P', 1), 'designs', 1:3));
end
