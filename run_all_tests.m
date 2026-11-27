function summary = run_all_tests(mode)
%RUN_ALL_TESTS  Runs every MATLAB test of the design study and prints one summary table.
%   Run from anywhere:   run_all_tests          (about 5 minutes)
%                        run_all_tests('full')  also runs the two long finite element
%                                               steps 3.5 (~30 min) and 3.6 (~1 h)
%
%   Each test compares a MATLAB design tool with the expected values that an
%   independent Python implementation wrote to calc/tests/*_test_cases.csv
%   (pass rule: within 0.1 % unless a row states its own tolerance). Some
%   Phase 3 tests check the saved results of a full run; this function runs
%   that step first when its results are missing. Needs MATLAB R2023b or newer;
%   steps 2.8, 3.5 and 3.6 also need the PDE Toolbox.
%   Returns a table with one row per test; errors if any test fails.

if nargin < 1, mode = 'quick'; end
full = strcmpi(mode, 'full');
root = fileparts(mfilename('fullpath'));
old = cd(root);
restore = onCleanup(@() cd(old));
setup();

% Tests that read the saved results of a full run: {test, run function, result file, long}
needs = {
    'test_step33', 'run_step32', 'step32', false
    'test_step34', 'run_step34', 'step34', false
    'test_step37', 'run_step37', 'step37', false
    'test_step38', 'run_step38', 'step38', false
    'test_step35', 'run_step35', 'step35', true
    'test_step36', 'run_step36', 'step36', true};

tests = dir(fullfile(root, 'calc', '**', 'test_*.m'));
[~, order] = sort(cellfun(@step_key, {tests.name}));
tests = tests(order);
n = numel(tests);
if n < 20
    error('run_all_tests:missing', 'Found %d test files, expected 20.', n);
end
names = strings(n, 1); values = zeros(n, 1); fails = zeros(n, 1);
seconds = zeros(n, 1); status = strings(n, 1);

for k = 1:n
    [~, name] = fileparts(tests(k).name);
    names(k) = name;
    t0 = tic;
    try
        j = find(strcmp(needs(:, 1), name));
        if ~isempty(j)
            mat = fullfile('calc', 'results', needs{j, 3}, [needs{j, 3} '.mat']);
            if ~isfile(mat) || (full && needs{j, 4})
                if needs{j, 4} && ~full
                    status(k) = "SKIPPED: needs " + needs{j, 2} + ", run run_all_tests('full')";
                    seconds(k) = toc(t0);
                    continue
                end
                if strcmp(name, 'test_step34') || strcmp(name, 'test_step35')
                    ensure('step32', 'run_step32');
                end
                if strcmp(name, 'test_step35')
                    ensure('step34', 'run_step34');
                end
                fprintf('Running %s first (its test checks the saved results) ...\n', needs{j, 2});
                evalc(needs{j, 2});
            end
        end
        fprintf('Running %s ...\n', name);
        out = run_one(name);
        tok = regexp(out, '(\d+) values, (\d+) failures', 'tokens');
        if isempty(tok)
            status(k) = "NO SUMMARY";
        else
            v = str2double(tok{end});
            values(k) = v(1); fails(k) = v(2);
            if v(2) == 0
                status(k) = "PASS";
            else
                status(k) = "FAIL";
            end
        end
    catch err
        status(k) = "ERROR: " + string(err.message);
    end
    seconds(k) = toc(t0);
    close all force
end

summary = table(names, values, fails, round(seconds, 1), status, ...
    'VariableNames', {'test', 'values', 'failures', 'seconds', 'status'});
disp(summary)
ran = ~startsWith(summary.status, "SKIPPED");
total = sprintf('%d tests run, %d values checked, %d failures, %d skipped, %d not passing', ...
    sum(ran), sum(values), sum(fails), sum(~ran), sum(ran & summary.status ~= "PASS"));
fprintf('TOTAL: %s\n', total);
md = getenv('GITHUB_STEP_SUMMARY');         % on GitHub Actions: show the table on the run page
if ~isempty(md)
    fid = fopen(md, 'a');
    fprintf(fid, '### MATLAB tests\n\n%s\n\n| Test | Values | Failures | Seconds | Status |\n| --- | --- | --- | --- | --- |\n', total);
    for k = 1:n
        fprintf(fid, '| %s | %d | %d | %.1f | %s |\n', names(k), values(k), fails(k), seconds(k), ...
                strrep(char(status(k)), '|', '/'));
    end
    fclose(fid);
end
if any(ran & summary.status ~= "PASS")
    error('run_all_tests:failed', 'Some tests did not pass.');
end
end

function ensure(step, fn)
% Runs fn when the saved results of step are missing.
if ~isfile(fullfile('calc', 'results', step, [step '.mat']))
    fprintf('Running %s first ...\n', fn);
    evalc(fn);
end
end

function key = step_key(file)
% Sort key: phase and step number from the test file name (test_rgb_sizing is step 1.3).
tok = regexp(file, 'test_step(\d)(\d+)', 'tokens', 'once');
if isempty(tok)
    key = 103;
else
    key = 100 * str2double(tok{1}) + str2double(tok{2});
end
end

function out = run_one(name)
% Runs one test script in its own workspace and returns its printed output.
out = evalc(name);
end
