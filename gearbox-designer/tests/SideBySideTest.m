classdef SideBySideTest < matlab.unittest.TestCase
    % Independent calculations next to each other give what they give one after the other, with the Parallel
    % Computing Toolbox and without it. The tests with processes are left out inside a process of a test run.

    properties
        Heard                   % what told was called with
    end

    methods (TestMethodTeardown)
        function release(tc)
            gbd.calc.shared.sideBySide([]);
            gbd.calc.shared.pace([]);
            gbd.calc.shared.toolbox('pde', []);
            tc.Heard = [];
        end
    end

    methods (Test)
        function testOneAfterTheOther(tc)
            gbd.calc.shared.sideBySide(1);
            checkCalls(tc);
        end

        function testNextToEachOther(tc)
            processes(tc, 2);
            checkCalls(tc);
            pool = gcp('nocreate');
            tc.assertNotEmpty(pool);
            a = gbd.calc.shared.sideBySide(@(x) feature('getpid'), {1, 2, 3});
            tc.verifyTrue(~ismember(feature('getpid'), [a{:}]), 'they run in processes of their own');
            tc.verifyTrue(pool == gcp('nocreate'), 'the processes wait for the next call');
        end

        function testRoomFollowsTheFreeMemory(tc)
            % How many would run together, asked without starting anything.
            room = @(n, mb) gbd.calc.shared.sideBySide('room', n, mb);
            tc.verifyEqual(room(4, 1e9), 1, 'one, however little memory is free');
            tc.verifyEqual(room(1, 0), 1);
            gbd.calc.shared.sideBySide(1);
            tc.verifyEqual(room(4, 0), 1);
            free = gbd.calc.shared.freeMemory();
            tc.verifyTrue(isnan(free) || free > 0);
            [mb, way] = gbd.calc.housingfea.solverMemory(150000);
            tc.verifyGreaterThan(mb, gbd.calc.housingfea.solverMemory(), 'a finer mesh takes more');
            tc.verifyGreaterThan(way, mb);
            processes(tc, []);
            if free > 6000 && feature('numcores') > 1 && isempty(gcp('nocreate'))
                tc.verifyEqual(room(4, [1e9, 100, 100, 100]), 1, 'the largest are counted first');
                tc.verifyEqual(room(4, [1e9, 1e9, 100, 100]), 1);
                tc.verifyGreaterThan(room(4, [2000, 100, 100, 100]), 1);
            end
            processes(tc, 3);
            tc.verifyLessThanOrEqual(room(2, 0), 2);
            tc.verifyGreaterThan(room(4, 1e9), 1, 'a number fixed for the tests asks no memory');
        end

        function testLittleFreeMemoryIsSaid(tc)
            % One sentence with what helps, before the housing is solved. Nothing where the memory is enough or unknown.
            needs = gbd.calc.housingfea.solverMemory();
            tc.verifyEmpty(gbd.ui.memoryNote('tr', needs));
            tc.verifyEmpty(gbd.ui.memoryNote('en', NaN));
            for lang = {'tr', 'en'}
                s = gbd.ui.memoryNote(lang{1}, 1229);
                tc.assertNumElements(s, 1);
                tc.verifySubstring(s{1}, [gbd.ui.fmt(1.2, lang{1}) ' GB']);
                tc.verifySubstring(s{1}, [gbd.ui.fmt(round(needs / 1024, 1), lang{1}) ' GB']);
            end
        end

        function testSameBitsBothWays(tc)
            % A housing and thin discs of a real engine: the elements, their solution and the search of the walls.
            processes(tc, 2);
            res = gbd.run(gbd.accept.inputsOf('pt6a_1971'));
            f = @(h) deal(gbd.calc.housingfea.sizingRun(res, [], h), pi / h);
            [a, b] = gbd.calc.shared.sideBySide(f, {2.8, 2});
            gbd.calc.shared.sideBySide(1);
            [c, d] = gbd.calc.shared.sideBySide(f, {2.8, 2});
            tc.verifyTrue(isequaln(a, c), 'the same housing, bit for bit');
            tc.verifyEqual(b, d);
        end

        function testStopLetsEachKeepItsBest(tc)
            for many = [1 2]
                if many == 2
                    processes(tc, 2);
                else
                    gbd.calc.shared.sideBySide(1);
                end
                tc.Heard = [];
                a = gbd.calc.shared.sideBySide(@SideBySideTest.untilStopped, {40, 40, 40}, @(k, s) stopsAt(tc, k, s, 3));
                tc.verifyLessThan([a{:}], 40, 'none goes on to its end');
                tc.verifyError(@() gbd.calc.shared.sideBySide(@SideBySideTest.steps, {40, 40}, @(k, s) true), 'gbd:stopped');
            end
        end

        function testPaceIsHeardAndStops(tc)
            for many = [1 2]
                if many == 2
                    processes(tc, 2);
                else
                    gbd.calc.shared.sideBySide(1);
                end
                tc.Heard = [];
                gbd.calc.shared.pace(@(k, n) stopsAt(tc, k, n, Inf));
                gbd.calc.shared.sideBySide(@SideBySideTest.paced, {4, 4});
                tc.verifyEqual(sortrows(tc.Heard), sortrows(repmat([1:4; 4 4 4 4].', 2, 1)));
                gbd.calc.shared.pace(@(k, n) true);
                tc.verifyError(@() gbd.calc.shared.sideBySide(@SideBySideTest.paced, {4, 4}), 'gbd:stopped');
                gbd.calc.shared.pace([]);
            end
        end

        function testFirstErrorIsThrown(tc)
            for many = [1 2]
                if many == 2
                    processes(tc, 2);
                else
                    gbd.calc.shared.sideBySide(1);
                end
                tc.verifyError(@() gbd.calc.shared.sideBySide(@SideBySideTest.fails, {0, 0.6, 0.1, 5}), 'gbd:test600');
            end
        end

        function testAProcessLostIsNoLoss(tc)
            processes(tc, 2);
            home = feature('getpid');
            a = gbd.calc.shared.sideBySide(@(x) SideBySideTest.dies(x, home), {1, 2, 3});
            tc.verifyEqual(a, {2, 4, 6});
            a = gbd.calc.shared.sideBySide(@(x) 2 * x, {1, 2, 3});
            tc.verifyEqual(a, {2, 4, 6}, 'and the next call runs');
        end

        function testNoProcessInAProcess(tc)
            processes(tc, 2);
            a = gbd.calc.shared.sideBySide(@SideBySideTest.within, {1, 2});
            tc.verifyTrue(all(cellfun(@(p) isscalar(unique(p)), a)));
        end

        function testToolboxFixedHereIsFixedThere(tc)
            processes(tc, 2);
            gbd.calc.shared.toolbox('pde', false);
            a = gbd.calc.shared.sideBySide(@(x) gbd.calc.shared.toolbox('pde').ok, {1, 2});
            tc.verifyEqual(a, {false, false});
        end
    end

    methods (Static)
        function n = steps(n, tell)
            for k = 1:n
                tell(k);
                pause(0.05)
            end
        end

        function k = untilStopped(n, tell)
            try
                for k = 1:n
                    tell(k);
                    pause(0.1)
                end
            catch e
                assert(strcmp(e.identifier, 'gbd:stopped'))
                k = k - 1;
            end
        end

        function n = paced(n)
            for k = 1:n
                gbd.calc.shared.pace(k, n);
                pause(0.05)
            end
        end

        function x = fails(x)
            pause(x)
            if x > 0
                error(sprintf('gbd:test%.0f', 1000 * x), 'After %g s.', x);
            end
        end

        function y = dies(x, home)
            if x == 2 && feature('getpid') ~= home
                System.Diagnostics.Process.GetCurrentProcess().Kill();
            end
            y = 2 * x;
        end

        function p = within(~)
            p = gbd.calc.shared.sideBySide(@(x) feature('getpid'), {1, 2});
            p = [p{:}, feature('getpid')];
        end
    end
end

function checkCalls(tc)
tc.Heard = [];
[a, b] = gbd.calc.shared.sideBySide(@twoOf, {3; 5; 4}, @(k, s) stopsAt(tc, k, s, Inf));
tc.verifyEqual(a, {3; 5; 4});
tc.verifyEqual(b, {'3'; '5'; '4'});
tc.verifyEqual(sortrows(tc.Heard), [ones(3, 1), (1:3).'; 2 * ones(5, 1), (1:5).'; 3 * ones(4, 1), (1:4).'], 'every step is told');
tc.verifyEqual(gbd.calc.shared.sideBySide(@(x) x + 1, {1, 2}), {2, 3});
tc.verifyEqual(gbd.calc.shared.sideBySide(@(x) x + 1, {}), {});
end

function [n, t] = twoOf(n, tell)
SideBySideTest.steps(n, tell);
t = sprintf('%d', n);
end

function stop = stopsAt(tc, k, s, last)
tc.Heard(end + 1, :) = [k, s];
stop = s >= last;
end

function processes(tc, m)
tc.assumeTrue(~isempty(which('parpool')) && license('test', 'Distrib_Computing_Toolbox') == 1, 'the toolbox is needed');
tc.assumeEmpty(getCurrentTask(), 'this test runs in a process of its own');
gbd.calc.shared.sideBySide(m);
end
