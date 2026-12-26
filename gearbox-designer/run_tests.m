function results = run_tests(varargin)
%RUN_TESTS Run every test of the repository; an error when one fails.
%   run_tests() adds the repository folders to the path (gbd_setup), runs every test
%   class of the tests folder (about an hour and a half) and prints the totals. It raises
%   an error when a test fails (assertSuccess); a test filtered by its assumption (the
%   visible-window test where MATLAB cannot show windows) is reported, not an error.
%   run_tests('Shard', [k n]) runs share k of n, for n computers side by side: the n
%   shares take about the same time (suiteShare, with the times of tests/durations.csv)
%   and run every test once together. Here a filtered test is an error too, unless
%   tests/needs.csv names what it needs and this computer does not have it
%   (unexpectedSkips).
%   run_tests('Quick', true) runs only the short classes, those of a minute or less in
%   tests/durations.csv (quickClasses): about half an hour, before the long ones. It names
%   the classes without a time, which it leaves to the whole suite. With 'Shard' it runs
%   share k of n of the short classes.
%   run_tests('Advanced', true) runs only the classes for which tests/needs.csv names a
%   MATLAB product, on a computer that has the products; filtered tests as above.
%   run_tests(..., 'Times', file) writes how long each test took, in seconds, in the
%   form of tests/durations.csv; the files of the n shares one after the other are a new
%   tests/durations.csv.
%   results = run_tests(...) also returns the results (matlab.unittest.TestResult).

p = inputParser();
p.addParameter('Shard', [], @(x) isnumeric(x) && (isempty(x) || numel(x) == 2));
p.addParameter('Advanced', false, @(x) isscalar(x) && islogical(x));
p.addParameter('Quick', false, @(x) isscalar(x) && islogical(x));
p.addParameter('Times', '', @(x) ischar(x) || isstring(x));
p.parse(varargin{:});
o = p.Results;
root = fileparts(mfilename('fullpath'));
folder = fullfile(root, 'tests');
gbd_setup();
if nargin == 0
    r = runtests(folder);
else
    needs = gbd.lib.readLibrary(fullfile(folder, 'needs.csv'), {});
    suite = matlab.unittest.TestSuite.fromFolder(folder);
    if o.Advanced
        special = extractBefore(needs.test(strlength(needs.product) > 0) + "/", "/");
        suite = suite(ismember(classOf({suite.Name}), special));
    end
    times = readlines(fullfile(folder, 'durations.csv'));
    if o.Quick && ~isempty(suite)
        [short, unmeasured] = quickClasses({suite.Name}, times);
        suite = suite(short);
        if ~isempty(unmeasured)
            fprintf('run_tests: not in the quick stage, no time in tests/durations.csv: %s\n', strjoin(unmeasured, ', '));
        end
    end
    if ~isempty(o.Shard) && ~isempty(suite)
        suite = suite(suiteShare({suite.Name}, times, o.Shard));
    end
    r = runClasses(suite, char(o.Times));
end
for x = r([r.Failed])
    fprintf('run_tests: failed %s\n', x.Name);
end
fprintf('run_tests: %d passed, %d failed, %d incomplete, %.0f s\n', nnz([r.Passed]), ...
    nnz([r.Failed]), nnz([r.Incomplete]), sum([r.Duration]));
if ~isempty(r), assertSuccess(r); end           % empty: no class needs a product
if nargin > 0
    installed = ver();
    bad = unexpectedSkips({r([r.Incomplete]).Name}, needs, {installed.Name});
    assert(isempty(bad), 'run_tests:skipped', ...
        'Tests that did not run, for no reason tests/needs.csv gives: %s', strjoin(bad, ', '));
end
if nargout > 0
    results = r;
end
end

function r = runClasses(suite, file)
% The tests of suite, a class at a time with its windows closed after it, and their times
% written to file ('' for none): a line per class for what it spends outside its tests
% (its setup), a line per test.
r = matlab.unittest.TestResult.empty(1, 0);
of = classOf({suite.Name});
lines = "test;seconds";
for c = reshape(unique(of, 'stable'), 1, [])
    clock = tic;
    one = run(suite(strcmp(of, c{1})));
    took = toc(clock);
    close all force
    r = [r, reshape(one, 1, [])]; %#ok<AGROW>
    lines = [lines, sprintf("%s;%.1f", c{1}, max(0, took - sum([one.Duration]))), ...
        arrayfun(@(x) sprintf("%s;%.1f", x.Name, x.Duration), reshape(one, 1, []))]; %#ok<AGROW>
    fprintf('run_tests: %s %d passed, %d failed, %d incomplete, %.0f s\n', c{1}, nnz([one.Passed]), ...
        nnz([one.Failed]), nnz([one.Incomplete]), took);
end
if ~isempty(file)
    writelines(lines, file);
end
end

function c = classOf(names)
% The test class of each test name.
c = regexp(names, '^\w+', 'match', 'once');
end
