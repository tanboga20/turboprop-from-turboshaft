classdef InThreadsTest < matlab.unittest.TestCase
    % Calculations on several cores within this MATLAB (gbd.calc.shared.inThreads): the results, the words, an
    % error and a stop are those of one after the other.

    properties (TestParameter)
        many = {1, 2}
    end

    properties
        Said = zeros(0, 2)
    end

    methods (TestMethodSetup)
        function free(tc)
            tc.addTeardown(@() gbd.calc.shared.inThreads([]));
        end
    end

    methods (Test)
        function testResultsAndWords(tc, many)
            use(tc, many);
            [y, name] = run(tc, {struct('n', 3); struct('n', 5); struct('n', 0)});
            tc.verifyEqual(y, {6; 10; 0});
            tc.verifyEqual(name, {'n3'; 'n5'; 'n0'});
            tc.verifyEqual(sortrows(tc.Said), [ones(3, 1), (1:3)'; 2 * ones(5, 1), (1:5)']);
            tc.verifyEqual(tc.Said(tc.Said(:, 1) == 2, 2), (1:5)', 'the words of one come in their order');
            tc.verifyEqual(run(tc, {}), {});
        end

        function testWhatAThreadCannotDoRunsHere(tc, many)
            use(tc, many);
            [y, name] = run(tc, {struct('n', 1), struct('n', 2, 'java', true), struct('n', 1)});
            tc.verifyEqual(y, {2, 4, 2});
            tc.verifyEqual(name, {'n1', 'n2', 'n1'});
        end

        function testItsOwnErrorIsThrown(tc, many)
            use(tc, many);
            tc.verifyError(@() run(tc, {struct('n', 1), struct('n', 1, 'fails', true)}), 'gbd:test:own');
            tc.verifyEqual(run(tc, {struct('n', 1), struct('n', 2)}), {2, 4}, 'the next call works again');
        end

        function testAStopEndsAll(tc, many)
            use(tc, many);
            t = tic;
            stops = @() gbd.calc.shared.inThreads(@threadTrial, repmat({struct('n', 200, 'slow', true)}, 1, 3), ...
                @(k, varargin) toc(t) > 0.5, 1);
            tc.verifyError(stops, 'gbd:stopped');
            tc.verifyLessThan(toc(t), 8, 'thirty seconds of steps are left out');
        end

        function testWithinAThreadNoneBegins(tc, many)
            use(tc, many);
            y = run(tc, {struct('n', 1, 'within', true), struct('n', 1)});
            tc.verifyEqual(y, {{2, 4, 6}, 2});
        end

        function testNoMoreAtATimeThanAsked(tc, many)
            use(tc, many);
            run(tc, repmat({struct('n', 4, 'slow', true)}, 1, 3), 1, 2);
            third = find(tc.Said(:, 1) == 3, 1);
            tc.verifyTrue(any(tc.Said(1:third, 2) == 4), 'the third one waits until one of the first two is over');
        end

        function testLittleMemoryKeepsThemHere(tc)
            % a thread would not have Java and calculate the second one twice
            for needs = [1e9 Inf]
                tc.Said = zeros(0, 2);
                y = run(tc, {struct('n', 1), struct('n', 2, 'java', true)}, needs);
                tc.verifyEqual(y, {2, 4});
                tc.verifyEqual(tc.Said, [1 1; 2 1; 2 2]);
            end
        end
    end
end

function use(tc, many)
tc.assumeLessThanOrEqual(many, backgroundPool().NumWorkers, 'a licence of the Parallel Computing Toolbox is needed');
gbd.calc.shared.inThreads(many);
end

function varargout = run(tc, inputs, needs, varargin)
if nargin < 3
    needs = 1;
end
[varargout{1:max(nargout, 1)}] = gbd.calc.shared.inThreads(@threadTrial, inputs, @(k, ~, n) said(tc, k, n), needs, varargin{:});
end

function stop = said(tc, k, n)
tc.Said(end + 1, :) = [k n];
stop = false;
end
