classdef SuiteShareTest < matlab.unittest.TestCase
%SUITESHARETEST The shares of the suite that run_tests('Shard', [k n]) runs on n
%   computers (suiteShare), the short classes that run_tests('Quick', true) runs before
%   them (quickClasses, and the two stages of the workflow), and the tests it may leave out there (unexpectedSkips,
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
            % lists them for each stage, none takes 1.2 times the mean, and none takes three
            % quarters of the time after which the workflow stops a machine: the rest is for
            % setting up MATLAB and for a slower machine (else: more shares)
            [names, times, said] = deal(suiteNames(), durations(), stages(tc));
            for k = 1:2
                n = numel(str2num(regexp(said{k}, '(?<=share: )\[[\d, ]+\]', 'match', 'once'))); %#ok<ST2NM>
                minutes = str2double(regexp(said{k}, '(?<=timeout-minutes: )\d+', 'match', 'once'));
                tc.verifySubstring(said{k}, sprintf('${{ matrix.share }} %d]', n));
                if k == 1, in = names(quickClasses(names, times)); else, in = names; end
                s = arrayfun(@(j) secondsOf(in(suiteShare(in, times, [j n])), times), 1:n);
                tc.log(1, sprintf('%d shares: %s s', n, strjoin(compose('%.0f', s), ', ')));
                tc.verifyLessThan(max(s), 1.2 * mean(s), 'many tests without a time? Measure again: run_tests(..., ''Times'', file)');
                tc.verifyLessThan(max(s), 0.75 * 60 * minutes);
            end
        end

        function testTheQuickStageComesFirst(tc)
            % the workflow runs the short classes on every push to main and every pull request;
            % every test only once these are green, and not for a pull request
            said = stages(tc);
            tc.verifySubstring(said{1}, "run_tests('Quick', true, 'Shard', [");
            tc.verifySubstring(said{2}, "run_tests('Shard', [");
            tc.verifySubstring(said{2}, 'needs: quick');
            tc.verifySubstring(said{2}, "github.event_name != 'pull_request'");
            for k = 1:2
                tc.verifySubstring(said{k}, '!github.event.repository.private');
            end
        end

        function testShortClassesAreQuick(tc)
            % a class of a minute in all is quick, one of more is not, though each test is
            % short; the class's own time and a test that is not in the suite any more count;
            % a class without a time is not quick, and is named
            names = {'ATest/a', 'BTest/a', 'NewTest/a', 'ATest/b(p=1)', 'BTest/b', 'CTest/a', 'NewTest/b'};
            times = ["test;seconds"; "ATest;10"; "ATest/a;20"; "ATest/b(p=1);30.0"; "BTest;0.0"; ...
                "BTest/a;30"; "BTest/b;30.1"; "CTest;1"; "CTest/gone;59.5"; "CTest/a;0.1"; "test;seconds"; ""];
            [quick, unmeasured] = quickClasses(names, times);
            tc.verifyEqual(quick, logical([1 0 0 1 0 0 0]));
            tc.verifyEqual(unmeasured, {'NewTest'});
            [quick, unmeasured] = quickClasses(names, strings(0, 1));
            tc.verifyEqual(quick, false(1, 7));
            tc.verifyEqual(unmeasured, {'ATest', 'BTest', 'CTest', 'NewTest'});
        end

        function testTheQuickStageIsShort(tc)
            % of the repository: whole classes, a third of them at least, in less than a tenth of
            % the time of all
            [names, times] = deal(suiteNames(), durations());
            quick = quickClasses(names, times);
            of = regexp(names, '^\w+', 'match', 'once');
            tc.verifyEmpty(intersect(of(quick), of(~quick)));
            tc.verifyGreaterThan(numel(unique(of(quick))), numel(unique(of)) / 3);
            tc.verifyLessThan(secondsOf(names(quick), times), 0.1 * secondsOf(names, times));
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

function said = stages(tc)
% The two jobs of the permanent workflow, as text: the quick stage and the whole suite.
file = fullfile(folder(), '..', '.github', 'workflows', 'tests.yml');
tc.assumeTrue(isfile(file), 'this copy of the app has no workflow');
said = regexp(strrep(fileread(file), char(13), ''), '\n  (?=quick:|every:)', 'split');
tc.assertNumElements(said, 3);
said = said(2:3);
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
