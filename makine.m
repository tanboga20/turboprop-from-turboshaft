function makine(K, most, n, tools, until, stop)
%MAKINE One GitHub machine: the boxes of plan.json, taken by K MATLABs side by side.
%   Runs in the folder with gearbox-designer, plan.json and this file. This MATLAB is one of the K; the others are
%   workers of the Parallel Computing Toolbox. Each has its own copy of the program, so no test sees the files of
%   another. A worker draws no window on a screen (it runs with -nodisplay): boxes with screen come to this MATLAB
%   only, and a test a worker left out, for no reason tests/needs.csv gives, is run again here: also the tests of the
%   program's own processes, once the pool is gone.
%   What failed is run once more here too, alone on the machine and in a fresh copy, for tests with a time limit can
%   fail for their neighbours only. A test that passes only then is named ('@@ only alone'); a fault of the program
%   fails both times.
%   After most seconds the workers are stopped: their log says which test they were in. log.txt gets the lines of
%   gh_get.sh and collect.sh. A box begun and not finished is a failure.
%   until, stop: isci. n, tools: machine n of a run whose machines share one list (isci, share); tools: it has the toolboxes, does the
%   boxes that need them and then helps with the others. n = 0: one machine, a list of its own.
%   until: after so many seconds it takes no box that could not end in time, and a minute later begins no test (isci);
%   what is left is named, not failed.
if nargin < 5, until = Inf; end
if nargin < 6, stop = Inf; end
share = struct('n', n, 'K', K, 'tools', tools, 'until', until, 'stop', stop, 't0', posixtime(datetime('now')), 'screen', false);
t0 = tic;
root = pwd;
was = path;
here = fileparts(mfilename('fullpath'));
addpath(here);
if isfolder('claim'), rmdir('claim', 's'); end
mkdir('claim');
[~] = mkdir('ci_out');
plan = jsondecode(fileread(fullfile(root, 'plan.json')));
if ~iscell(plan), plan = num2cell(plan); end
for k = 1:K, copyfile('gearbox-designer', sprintf('w%d', k)); end
fprintf('copies %.0f s\n', toc(t0));
f = parallel.FevalFuture.empty();
broken = {};                          % the MATLABs that ended with an error of their own
if K > 1
    c = parcluster('Processes');
    c.NumWorkers = K - 1;
    p = parpool(c, K - 1, 'IdleTimeout', Inf, 'SpmdEnabled', false);
    fprintf('pool of %d: %.0f s\n', K - 1, toc(t0));
    for k = 1:K - 1, f(k) = parfeval(p, @isci, 0, root, k, {}, share); end
end
share.screen = true;
try
    isci(root, K, {}, share);
catch err
    broken{end + 1} = getReport(err, 'extended', 'hyperlinks', 'off');
end
cd(root);
if K > 1
    if ~wait(f, 'finished', max(1, most - toc(t0)))
        fprintf('stopped after %.0f s\n', most);
        cancel(f);
    end
    for x = f
        if ~isempty(x.Error) && ~contains(x.Error.identifier, 'ancel'), broken{end + 1} = getReport(x.Error, 'extended', 'hyperlinks', 'off'); end %#ok<AGROW>
        fprintf('%s\n', x.Diary);
    end
    delete(p);
end
text = joined(root, 1:K);
fprintf('first round over: %.0f s\n', toc(t0));

% what no MATLAB finished: a box that was begun is a failure; one that was not begun is seen to by toplam.py, or here
done = str2double(names(text, '(?m)^@d (\d+)'));
left = setdiff(1:numel(plan), done);
D = dir('claim');
begun = ismember(cellfun(@(p) p.box, reshape(plan(left), 1, [])), str2double({D([D.isdir]).name}));
over = ismember(cellfun(@(p) p.box, reshape(plan(left), 1, [])), str2double(names(text, '(?m)^@late (\d+)')));
late = [];
if n > 0                                    % the boxes over their time or not begun are named by the last job
    left = left(begun & ~over);
elseif isfinite(until)
    late = left(over | ~begun & ~cellfun(@(p) p.must, reshape(plan(left), 1, [])));
    left = setdiff(left, late);
end

% once more, alone: what failed, and what a worker left out
failed = names(text, '(?m)^@@ failed: (\w+/[^\n]*?)\s*$');
if numel(failed) > 40 || isfinite(until) && numel(failed) > 8, failed = {}; end      % so many fail for a fault
skipped = unexcused(names(joined(root, 1:K - 1), '(?m)^@i (.*?)\s*$'));
again = struct('class', {}, 'only', {}, 'but', {});
for x = reshape(unique(extractBefore(string([failed, skipped]), "/")), 1, [])
    m = unique([failed(startsWith(string(failed), x + "/")), skipped(startsWith(string(skipped), x + "/"))]);
    again(end + 1) = struct('class', char(x), 'only', {m}, 'but', {{}}); %#ok<AGROW>
end
alone = '';
if ~isempty(again)
    copyfile('gearbox-designer', 'w0');
    mkdir('claim0');
    path(was);
    clear functions %#ok<CLFUNC>
    addpath(here);
    isci(root, 0, num2cell(again));
    cd(root);
    alone = fileread('log0.txt');
end
ok = names(alone, '(?m)^@p (.*?)\s*$');
for x = reshape(intersect(failed, ok), 1, [])
    text = strrep(text, ['@@ failed: ' x{1} newline], ['@@ only alone: ' x{1} newline]);
end
row = @(c) reshape(c, 1, []);
screen = row(intersect(skipped, ok));
bad = row(setdiff(intersect(skipped, names(alone, '(?m)^@@ failed: (\w+/[^\n]*?)\s*$')), failed));
total = [0 0 0];
for c = regexp(text, '(?m)^@@ \w+: passed (\d+) failed (\d+) incomplete (\d+)', 'tokens'), total = total + str2double(c{1}); end
m = numel(intersect(failed, ok));
total = total + [m + numel(screen), numel(bad) - m, -numel(screen) - numel(bad)];
h = fopen('log.txt', 'w', 'n', 'UTF-8');
fprintf(h, '%s', text);
if ~isempty(alone), fprintf(h, '== alone ==\n%s\n', regexprep(alone, '(?m)^@', '#')); end
if ~isempty(bad), fprintf(h, '@@ failed: %s\n', bad{:}); end
if ~isempty(screen), fprintf(h, '@@ passed on the screen only: %s\n', screen{:}); end
out = setdiff(unexcused(names(text, '(?m)^@i (.*?)\s*$')), [screen, bad]);
if ~isempty(out), fprintf(h, '@@ left out, tests/needs.csv gives no reason: %s\n', strjoin(out, ', ')); end
if ~isempty(late)
    c = cellfun(@(p) p.class, plan(late), 'UniformOutput', false);
    fprintf(h, '@@ time up, left to the whole suite: %s\n', strjoin(unique(c), ' '));
end
for x = broken
    fprintf(h, '@@ failed: a MATLAB ended early: %s\n', strrep(x{1}, newline, ' | '));
    total(2) = total(2) + 1;
end
for x = left
    fprintf(h, '@@ failed: piece %d (%s) was not finished\n', x, plan{x}.class);
    total(2) = total(2) + 1;
end
fprintf(h, '@m %d MATLABs %.0f s\n@@ total: passed %d failed %d incomplete %d\n', K, toc(t0), total);
fclose(h);

    function s = unexcused(s)
        % the left out tests for which the table of the repository gives no reason on this machine
        if isempty(s), return, end
        cd(fullfile(root, sprintf('w%d', K)));
        gbd_setup();
        addpath(fullfile(pwd, 'tests'));
        have = ver();
        s = reshape(unexpectedSkips(s, gbd.lib.readLibrary(fullfile('tests', 'needs.csv'), {}), {have.Name}), 1, []);
        cd(root);
    end
end

function c = names(text, form)
c = regexp(text, form, 'tokens');
c = cellfun(@(x) x{1}, c, 'UniformOutput', false);
c = reshape(unique(c, 'stable'), 1, []);
end

function t = joined(root, which)
t = '';
for k = which
    f = fullfile(root, sprintf('log%d.txt', k));
    if isfile(f), t = [t, strrep(fileread(f), sprintf('\r'), ''), newline]; end %#ok<AGROW>
end
end
