function run_items(item)
%RUN_ITEMS One machine's share of a test run: classes, a part of a class, or a statement.
diary items.log
gbd_setup();
if startsWith(item, '@')
    try
        eval(extractAfter(item, 1));
        fprintf('\n@@ statement done\n');
    catch err
        fprintf('\n@@ failed: %s\n', strrep(getReport(err, 'extended', 'hyperlinks', 'off'), newline, ' | '));
    end
    diary off
    return
end
total = [0 0 0];
names = {};
for one = strsplit(item, ',')
    t = tic;
    q = [strsplit(strtrim(one{1}), {':', '/'}), {'', ''}];
    suite = matlab.unittest.TestSuite.fromFile(fullfile('tests', [q{1} '.m']));
    if ~isempty(q{2})
        suite = suite(mod(0:numel(suite) - 1, str2double(q{3})) == str2double(q{2}) - 1);
    end
    try
        r = runShared(suite);
        c = [nnz([r.Passed]), nnz([r.Failed]), nnz([r.Incomplete])];
        names = [names, {r([r.Failed]).Name}]; %#ok<AGROW>
        for x = r, fprintf('@t %s;%.1f\n', x.Name, x.Duration); end    % for tests/durations.csv (durations.py)
        fprintf('@t %s;%.1f\n', q{1}, max(0, toc(t) - sum([r.Duration])));
    catch err
        c = [0 1 0];
        names{end + 1} = [one{1} ' did not run: ' err.message]; %#ok<AGROW>
    end
    total = total + c;
    fprintf('\n@@ %s: passed %d failed %d incomplete %d (%.0f s)\n', one{1}, c, toc(t));
    close all force
end
fprintf('@@ total: passed %d failed %d incomplete %d\n', total);
for k = 1:numel(names), fprintf('@@ failed: %s\n', strrep(names{k}, newline, ' ')); end
diary off
end

function r = runShared(suite)
% With the Parallel Computing Toolbox (MORE_PROD=Parallel_Computing_Toolbox) two workers share the tests.
if numel(suite) < 3 || isempty(ver('parallel'))
    r = run(suite); return
end
p = gcp('nocreate');
if isempty(p)
    k = parcluster('Processes'); k.NumWorkers = 2; p = parpool(k, 2, 'IdleTimeout', Inf);
    wait(parfevalOnAll(p, @gbd_setup, 0)); wait(parfevalOnAll(p, @addpath, 0, fullfile(pwd, 'tests')));
end
r = runInParallel(matlab.unittest.TestRunner.withTextOutput, suite);
end
