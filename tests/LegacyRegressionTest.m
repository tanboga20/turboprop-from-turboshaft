classdef LegacyRegressionTest < matlab.unittest.TestCase
    methods (Test)
        function testPhase1Search(tc)
            % test_rgb_sizing reads calc/tests/step13_test_cases.csv relative
            % to the working folder, so run from a temp folder that has it.
            work = tempname;
            mkdir(fullfile(work, 'calc', 'tests'));
            root = fileparts(fileparts(mfilename('fullpath')));
            copyfile(fullfile(root, 'legacy', 'tests', 'step13_test_cases.csv'), ...
                     fullfile(work, 'calc', 'tests'));
            old = cd(work);
            tc.addTeardown(@() cd(old));
            R = run_rgb_sizing(tempname, rgb_inputs());
            tc.verifyEqual(sum(R.n_sets), 6367);
            tc.verifyEqual(R.n_designs, [2054 3158 521]);
            m = cellfun(@(L) L.mass.total, R.best_N);
            tc.verifyEqual(m, [80.8 79.1 78.7], 'AbsTol', 0.05);
            tc.verifyLessThanOrEqual(R.best.mass.total, min(m) + 0.5);
        end
    end
end
