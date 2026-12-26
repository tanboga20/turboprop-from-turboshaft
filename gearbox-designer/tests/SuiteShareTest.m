classdef SuiteShareTest < matlab.unittest.TestCase
%SUITESHARETEST The shares of the suite that run_tests('Shard', [k n]) runs on n
%   computers (suiteShare), and the tests it may leave out there (unexpectedSkips,
%   tests/needs.csv).

    methods (Test)
        function testSharesRunEveryTestOnce(tc)
            % the tests of the repository with their measured times, whatever n is
            names = suiteNames();
            for n = [1 2 10 13]
                in = zeros(size(names));
                for k = 1:n
                    in = in + suiteShare(names, durations(), [k n]);
                end
                tc.verifyEqual(in, ones(size(names)), sprintf('%d shares', n));
            end
        end

        function testSharesAreEven(tc)
            % with the measured times: of the shares of the permanent workflow, as its file
            % lists them, none takes 1.2 times the mean, and none takes three quarters of
            % the time after which the workflow stops a machine: the rest is for setting up
            % MATLAB and for a slower machine (else: more shares)
            [names, times] = deal(suiteNames(), durations());
            file = fullfile(folder(), '..', '.github', 'workflows', 'tests.yml');
            tc.assumeTrue(isfile(file), 'this copy of the app has no workflow');
            said = fileread(file);
            n = numel(str2num(regexp(said, '(?<=share: )\[[\d, ]+\]', 'match', 'once'))); %#ok<ST2NM>
            minutes = str2double(regexp(said, '(?<=timeout-minutes: )\d+', 'match', 'once'));
            tc.verifySubstring(said, sprintf('${{ matrix.share }} %d]', n));
            s = arrayfun(@(k) secondsOf(names(suiteShare(names, times, [k n])), times), 1:n);
            tc.log(1, sprintf('%d shares: %s s', n, strjoin(compose('%.0f', s), ', ')));
            tc.verifyLessThan(max(s), 1.2 * mean(s), 'many tests without a time? Measure again: run_tests(..., ''Times'', file)');
            tc.verifyLessThan(max(s), 0.75 * 60 * minutes);
        end

        function testLongClassIsCutAndShortOnesAreWhole(tc)
            names = [compose('LongTest/t%d', 1:8), {'ATest/a', 'ATest/b', 'BTest/a(p=1)', 'BTest/a(p=2)'}];
            times = ["test;seconds"; "LongTest;4"; compose("LongTest/t%d;20", (1:8)'); ...
                "ATest;1"; "ATest/a;30"; "ATest/b;1"; "BTest/a(p=1);25"; "BTest/a(p=2);6"];
            total = zeros(1, 4);
            for k = 1:4
                mine = suiteShare(names, times, [k 4]);
                tc.verifyTrue(any(mine(1:8)), 'a piece of the long class in every share');
                tc.verifyEqual(mine(9), mine(10), 'ATest whole');
                total(k) = secondsOf(names(mine), times);
            end
            tc.verifyLessThan(max(total), 1.35 * mean(total));
        end

        function testUnmeasuredTestsRunToo(tc)
            % no line, a time of zero, a line of a test that is gone, a repeated heading
            names = {'NewTest/a', 'NewTest/b', 'ZeroTest/a'};
            for times = {strings(0, 1), ["test;seconds"; "ZeroTest;0.0"; "ZeroTest/a;0.0"; "test;seconds"; "GoneTest/x;900"; ""]}
                in = suiteShare(names, times{1}, [1 2]) + suiteShare(names, times{1}, [2 2]);
                tc.verifyEqual(in, [1 1 1]);
            end
        end

        function testMoreSharesThanTests(tc)
            n = arrayfun(@(k) nnz(suiteShare({'ATest/a', 'ATest/b'}, strings(0, 1), [k 5])), 1:5);
            tc.verifyEqual(sort(n), [0 0 0 1 1]);
        end

        function testNoSuchShare(tc)
            for share = {[0 8], [9 8], [1.5 8]}
                tc.verifyError(@() suiteShare({'ATest/a'}, strings(0, 1), share{1}), 'suiteShare:share');
            end
        end

        function testSkipsNeedAReason(tc)
            needs = table(["ATest"; "BTest"; "BTest/b"], [missing; "Some Toolbox"; missing], ...
                ["an executable"; "a toolbox"; "a program"], 'VariableNames', {'test', 'product', 'reason'});
            skips = {'ATest/a', 'BTest/a(p=1)', 'BTest/b', 'CTest/a'};
            tc.verifyEqual(unexpectedSkips(skips, needs, {'MATLAB'}), {'CTest/a'});
            % where the product is installed its tests must run; the program is still a reason
            tc.verifyEqual(unexpectedSkips(skips, needs, {'MATLAB', 'Some Toolbox'}), {'BTest/a(p=1)', 'CTest/a'});
            tc.verifyEmpty(unexpectedSkips({}, needs, {'MATLAB'}));
        end

        function testNeedsNameTestsOfTheSuite(tc)
            needs = gbd.lib.readLibrary(fullfile(folder(), 'needs.csv'), {});
            names = regexprep(suiteNames(), '\(.*$', '');
            known = [names, regexp(names, '^\w+', 'match', 'once')];
            tc.verifyEmpty(setdiff(needs.test, known));
            tc.verifyEqual(numel(unique(needs.test)), height(needs));
            tc.verifyTrue(all(strlength(needs.reason) > 0));
        end
    end
end

function d = folder()
d = fileparts(mfilename('fullpath'));
end

function names = suiteNames()
% The names of every test of the repository, read once.
persistent kept
if isempty(kept)
    suite = matlab.unittest.TestSuite.fromFolder(folder());
    kept = {suite.Name};
end
names = kept;
end

function lines = durations()
lines = readlines(fullfile(folder(), 'durations.csv'));
end

function s = secondsOf(names, times)
% The time of the tests names: theirs and that of each of their classes, once.
t = split(times(contains(times, ";")), ";");
s = sum(str2double(t(ismember(t(:, 1), [names, unique(regexp(names, '^\w+', 'match', 'once'))]), 2)), 'omitnan');
end
