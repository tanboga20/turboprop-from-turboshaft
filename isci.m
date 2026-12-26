function isci(root, k, plan, share)
%ISCI One MATLAB of a GitHub machine: takes boxes of tests from the list until it is empty.
%   The list is root/plan.json: a row of structs with class, only (names of its tests, [] for all), but (names that
%   another piece has), and of its box: box (number), s (seconds), tools, screen, pool, must. All goes to root/log<k>.txt:
%   the output of the tests, per test its seconds (@t), what did not run (@i) and per piece the lines of gh_get.sh (@@).
%   '@' in class runs the statement behind it. plan: the pieces that failed, run again alone.
%   share (struct n, K, tools, until, t0, screen): the machines of the run have one list together, in boxes of some minutes.
%   A box belongs to the MATLAB that sets the mark refs/claims/<run>/<box> in the repository first; GitHub refuses
%   the second. So a fast machine does more of them than a slow one. n = 0: one machine alone, no marks there.
%   until: seconds after t0 (posixtime) at which the machine should be done (Inf: with all). The boxes stand in the
%   order of their weight then; one is taken only if it ends in time, by its seconds in the plan and by how much
%   longer than told the boxes before it took here, and a minute after until no test of it begins any more (Saat; the
%   line @late <box>). A box with must is taken always and run to its end.
%   stop: seconds after t0 after which it takes no new box, must or not; a box it has is run to its end (Inf: never). screen: this MATLAB has a screen
%   to draw windows on; only it takes the boxes with screen, and it takes them first. It holds the pool the others
%   are workers of, so it takes no box with pool, whose tests start processes themselves.
cd(fullfile(root, sprintf('w%d', k)));
claims = fullfile(root, 'claim');
if nargin < 3 || isempty(plan)
    plan = jsondecode(fileread(fullfile(root, 'plan.json')));
    if ~iscell(plan), plan = num2cell(plan); end
else
    claims = fullfile(root, 'claim0');
end
if nargin < 4, share = []; end
again = endsWith(claims, 'claim0');
file = fullfile(root, sprintf('log%d.txt', k));
setenv('KTH', sprintf('%d', k));      % the number of this MATLAB, for what measures
gbd_setup();
if ~isempty(which('gbd.calc.shared.sideBySide'))        % the program starts no processes while the pool of makine is at work
    if again, gbd.calc.shared.sideBySide([]); else, gbd.calc.shared.sideBySide(1); end
end
if ~again                             % how fast this machine is now, with its other MATLABs at work: they differ by 2
    say(file, '@cpu %s\n@b %.2f s\n', getenv('PROCESSOR_IDENTIFIER'), speed());
end
box = 1:numel(plan);                  % the machine's own list: each piece is a box
if ~isempty(share), box = reshape(cellfun(@(p) p.box, plan), 1, []); end
took = [0 0];                         % seconds of the boxes done here, as they were and as the plan told them
order = nextBox(root, k, plan, box, share);
while true
    b = order(claims, max(1.5, took(1) / max(1, took(2))));
    if isempty(b), break, end
    tb = tic;
    limit = Inf;
    if ~isempty(share) && ~plan{find(box == b, 1)}.must, limit = share.t0 + share.until + 60; end
    ended = true;
    for n = find(box == b)
        p = plan{n};
        t = tic;
        if startsWith(p.class, '@')
            try
                eval(extractAfter(p.class, 1));
                say(file, '\n@@ statement done\n@d %d\n', n);
            catch err
                say(file, '\n@@ failed: %s\n@d %d\n', strrep(getReport(err, 'extended', 'hyperlinks', 'off'), newline, ' | '), n);
            end
            continue
        end
        try
            s = matlab.unittest.TestSuite.fromFile(fullfile(pwd, 'tests', [p.class '.m']));
            names = {s.Name};
            whole = numel(s);
            s = s(chosen(names, p));
            if ~isempty(p.only)
                gone = setdiff(cellstr(p.only), names);
                if ~isempty(gone), say(file, '@gone %s\n', gone{:}); end
            end
            if isempty(s), error('isci:nothing', 'none of the tests the plan names exists'); end
            if ~again && ~isempty(share) && share.K > 1 && isfield(p, 'apart') && p.apart
                % left out here: makine runs what a worker left out when the others are done and the machine is free
                for x = s, say(file, '\n@i %s', x.Name); end
                say(file, '\n@n %s;%d;%d\n@@ %s: passed 0 failed 0 incomplete %d (0 s) MATLAB %d, runs alone at the end\n@d %d\n', p.class, whole, numel(s), p.class, numel(s), k, n);
                continue
            end
            [runner, clock] = runnerTo(file, k, strcmp(getenv('HARITA'), '1') && ~again, limit);
            from = dir(file);
            try
                r = run(runner, s);
            catch err
                if ~strcmp(err.identifier, 'isci:time'), rethrow(err); end
                stopped(file, from, p.class, clock, toc(t), k, b);
                ended = false;
                close all force
                break
            end
            say(file, '\n@s %s;%.1f\n', p.class, clock.Setup);
            for x = r, say(file, '@t %s;%.1f\n', x.Name, x.Duration); end
            say(file, '@t %s;%.1f\n@n %s;%d;%d\n', p.class, max(0, toc(t) - sum([r.Duration])), p.class, whole, numel(s));
            c = [nnz([r.Passed]), nnz([r.Failed]), nnz([r.Incomplete])];
            say(file, '@@ %s: passed %d failed %d incomplete %d (%.0f s) MATLAB %d\n', p.class, c, toc(t), k);
            for x = r([r.Failed]), say(file, '@@ failed: %s\n', x.Name); end
            for x = r([r.Incomplete] & ~[r.Failed]), say(file, '@i %s\n', x.Name); end
            if again, for x = r([r.Passed]), say(file, '@p %s\n', x.Name); end, end
        catch err
            say(file, '\n@@ %s: passed 0 failed 1 incomplete 0 (%.0f s) MATLAB %d\n@@ failed: the class %s did not run: %s\n', ...
                p.class, toc(t), k, p.class, strrep(getReport(err, 'extended', 'hyperlinks', 'off'), newline, ' | '));
        end
        say(file, '@d %d\n', n);
        close all force
    end
    if ~isempty(share) && ended
        say(file, '@box %d\n', b);
        took = took + [toc(tb), plan{find(box == b, 1)}.s];
    end
end
end

function f = nextBox(root, k, plan, box, share)
% f(claims, slow) takes the next box for this MATLAB; [] when none is left that ends in time (slow: the time of a box
% here over that of the plan).
left = unique(box, 'stable');
if isempty(share)
    f = @own;
    return
end
all0 = left;
one = arrayfun(@(b) find(box == b, 1), left);
sec = reshape(cellfun(@(p) p.s, plan(one)), 1, []);
must = reshape(cellfun(@(p) p.must, plan(one)), 1, []);
has = @(what) arrayfun(@(b) any(cellfun(@(p) p.(what), plan(box == b))), left);
[tools, screen, pool] = deal(has('tools'), has('screen'), has('pool') & share.K > 1);
if share.screen
    left = [left(screen & must), left(screen & ~must), left(~screen & ~pool)];
else
    left = left(~screen);
end
tools = ismember(left, all0(tools));
if share.tools, left = [left(tools), left(~tools)]; else, left = left(~tools); end
if share.n == 0
    f = @own;
    return
end
git = @(varargin) system(['git -C "' root '" ' sprintf(varargin{:})]);
run = sprintf('refs/claims/%s-%s/', getenv('GITHUB_REF_NAME'), getenv('GITHUB_RUN_ATTEMPT'));
[~, sha] = git('-c user.name=tests -c user.email=tests@example.com commit-tree 4b825dc642cb6eb9a060e54bf8d69288fbee4904 -m "machine %d MATLAB %d"', share.n, k);
sha = regexp(sha, '[0-9a-f]{40}', 'match', 'once');
first = (share.n - 1) * share.K + k;
f = @shared;

    function inTime(slow)
        % the boxes that would end too late here go out of the list of this MATLAB
        if posixtime(datetime('now')) - share.t0 > share.stop, left = []; end
        if ~isfinite(share.until), return, end
        [~, j] = ismember(left, all0);
        now = posixtime(datetime('now')) - share.t0;
        left = left(must(j) | now + sec(j) * slow <= share.until);
    end

    function b = own(claims, slow)
        b = [];
        if ~isempty(share), inTime(slow); end
        while ~isempty(left) && isempty(b)
            if java.io.File(fullfile(claims, sprintf('%d', left(1)))).mkdir(), b = left(1); end
            left(1) = [];
        end
    end

    function b = shared(claims, slow)
        b = [];
        inTime(slow);
        for lost = 1:200
            [bad, t] = git('ls-remote origin "%s*"', run);
            if ~bad
                left = left(~ismember(left, str2double(extractAfter(string(regexp(t, [run '\d+'], 'match')), run))));
            end
            if isempty(left), return, end
            j = min(first, numel(left));    % each begins at a place of its own, then takes the longest that is left
            [bad, t] = git('push origin %s:%s%d', sha, run, left(j));
            if ~bad && ~contains(t, 'rejected')
                b = left(j);
                left(j) = [];
                first = 1;
                mkdir(fullfile(claims, sprintf('%d', b)));
                return
            end
            pause(rand);
            if lost > 20, pause(10); end    % the network: the box stays for the others or for the last check
        end
    end
end

function stopped(file, from, c, clock, sec, k, b)
% The lines of a class whose time was over: run gave no results, so what failed is read from its text.
text = '';
if ~isempty(from)
    h = fopen(file, 'r', 'n', 'UTF-8');
    fseek(h, from.bytes, 'bof');
    text = strrep(fread(h, Inf, '*char')', sprintf('\r'), '');
    fclose(h);
end
first = @(c) unique(cellfun(@(x) x{1}, reshape(c, 1, []), 'UniformOutput', false));
bad = first(regexp(text, '(?m)^\s*(?:Verification failed|Assertion failed|Fatal assertion failed|Error occurred) in (\w+/.+?)(?:\.| and it did not run.*?)\s*$', 'tokens'));
out = setdiff(first(regexp(text, '(?m)^\s*(\w+/.+?) was filtered\.?\s*$', 'tokens')), bad);
say(file, '\n@s %s;%.1f\n', c, clock.Setup);
for j = 1:numel(clock.Done), say(file, '@t %s;%.1f\n', clock.Done{j}, clock.Took(j)); end
say(file, '@@ %s: passed %d failed %d incomplete %d (%.0f s) MATLAB %d, stopped: the time is over\n', c, ...
    numel(setdiff(clock.Done, [bad(:); out(:)])), numel(bad), numel(out), sec, k);
if ~isempty(bad), say(file, '@@ failed: %s\n', bad{:}); end
if ~isempty(out), say(file, '@i %s\n', out{:}); end
say(file, '@late %d\n', b);
end

function [runner, clock] = runnerTo(file, k, map, limit)
% The text a test run prints in the command window, written to the file: a worker shows none. map: with the list of
% the program's files each test runs (Harita). limit: no test begins after it (Saat).
import matlab.unittest.plugins.*
out = ToFile(file);
runner = matlab.unittest.TestRunner.withNoPlugins();
runner.addPlugin(TestRunProgressPlugin.withVerbosity(2, out));
runner.addPlugin(DiagnosticsOutputPlugin(out));
clock = Saat(limit);
runner.addPlugin(clock);
if map
    runner.addPlugin(Harita(fullfile(fileparts(file), 'ci_out', sprintf('harita%d.csv', k)), pwd));
end
end

function t = speed()
% A fixed piece of work of the kind the program does: numbers in loops, structs, texts.
t = tic;
s = struct('a', 0);
for k = 1:4e6, s.a = s.a + sqrt(mod(k, 97)); end
c = cell(1, 4e4);
for k = 1:4e4, c{k} = sprintf('%d;%.3f', k, s.a / k); end
[~] = numel(strjoin(regexprep(c, '(\d)\.', '$1,'), newline));
[~] = sum(eig(magic(600)));
t = toc(t);
end

function say(file, form, varargin)
h = fopen(file, 'a', 'n', 'UTF-8');
fprintf(h, form, varargin{:});
fclose(h);
end

function tf = chosen(names, p)
% Which of the tests belong to the piece: those of only, or all but those of but. A test the plan does not
% know is in the piece with but: a new test always runs.
tf = true(size(names));
if ~isempty(p.only)
    tf = ismember(names, p.only);
elseif ~isempty(p.but)
    tf = ~ismember(names, p.but);
end
end
