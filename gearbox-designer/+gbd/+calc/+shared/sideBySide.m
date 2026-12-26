function varargout = sideBySide(fcn, inputs, told, needs)
%SIDEBYSIDE Long calculations that do not need each other, next to each other where the computer can.
%   [a, b, ...] = gbd.calc.shared.sideBySide(fcn, inputs) calls [a{k}, b{k}, ...] = fcn(inputs{k}) for each cell of
%   inputs. a, b, ... are cells of the size of inputs. fcn is no nested function: what it changes elsewhere is lost.
%   [...] = gbd.calc.shared.sideBySide(fcn, inputs, told) calls fcn(inputs{k}, tell). fcn calls tell(...) before each
%   of its steps, and told(k, ...) is called here with the same values. Once told returns true, tell ends with the
%   error gbd:stopped, in every calculation. fcn may take that error and return the best it has. A watcher of
%   gbd.calc.shared.pace is told and stops them in the same way. With [] for told, fcn has one input.
%   [...] = gbd.calc.shared.sideBySide(fcn, inputs, told, needs): needs [MB] is the most memory one of them takes, or a
%   number for each. Left out, it is 800.
%   An error of fcn ends all of them and is thrown here, the first one in the order of inputs.
%
%   With the Parallel Computing Toolbox each calculation gets a process of its own, as many at a time as the computer
%   has cores and free memory for. Else, and in such a process itself, they run one after the other. A process computes
%   with as many threads as MATLAB does here, so the results are the same to the last bit both ways. The processes take
%   about half a minute to start and wait a quarter of an hour for the next call. If they cannot start, the
%   calculations run here, for the next quarter of an hour too. So does one whose process is gone or has not begun after
%   two minutes. Nothing is asked.
%
%   many = gbd.calc.shared.sideBySide('room', n, needs) says how many of n would run at a time now, and starts nothing.
%   gbd.calc.shared.sideBySide(m) fixes for the tests how many run at a time (1: one after the other), until
%   gbd.calc.shared.sideBySide([]) releases it.

persistent fixed
if nargin == 1
    fixed = fcn;
    return
elseif ischar(fcn)
    [~, varargout{1}] = poolFor(inputs, told, fixed, false);
    return
end
if nargin < 3
    told = [];
end
if nargin < 4
    needs = 800;
end
[pool, many] = poolFor(numel(inputs), needs, fixed, true);
if many < 2
    out = oneByOne(fcn, inputs, told, nargout);
else
    out = nextToEachOther(pool, many, fcn, inputs, told, nargout);
end
varargout = cell(1, nargout);
for j = 1:nargout
    varargout{j} = reshape(out(:, j), size(inputs));
end
end

function [pool, many] = poolFor(n, needs, fixed, start)
% The processes, and how many of them calculate at a time. 1: the calculations run here. Without start none begins.
[IDLE, SPARE, MINUTES] = deal(1000, 500, 15);         % a process before it calculates [MB], what is left to others [MB]
persistent refused
[pool, many] = deal([], 1);
there = ~isempty(which('parpool')) && (isdeployed || license('test', 'Distrib_Computing_Toolbox'));
if n < 2 || isequal(fixed, 1) || ~isempty(refused) && toc(refused) < 60 * MINUTES || ~there || ~isempty(getCurrentTask())
    return
end
pool = gcp('nocreate');
if ~isempty(pool) && ~isa(pool, 'parallel.ProcessPool')      % the reader's own, of another kind
    return
end
if isempty(fixed)
    room = gbd.calc.shared.freeMemory() - SPARE;
    if isnan(room)
        room = 0;
    end
    each = sort(needs(:).' .* ones(1, n) + IDLE * isempty(pool), 'descend');
    many = min(nnz(cumsum(each) <= room), feature('numcores'));
else
    many = min(n, fixed);
end
if many > 1 && isempty(pool) && start
    try
        c = parcluster('Processes');
        [c.NumWorkers, c.NumThreads] = deal(many, maxNumCompThreads);
        pool = parpool(c, many, 'IdleTimeout', MINUTES, 'SpmdEnabled', false);
    catch
        [refused, many] = deal(tic, 1);
    end
end
if ~isempty(pool)
    many = min(many, pool.NumWorkers);
end
many = max(many, 1);
end

function out = oneByOne(fcn, inputs, told, outputs)
out = cell(numel(inputs), max(outputs, 1));
stopped = false;
for k = 1:numel(inputs)
    [out{k, 1:outputs}] = called(fcn, inputs{k}, @(varargin) tell(k, varargin), ~isempty(told));
end

    function tell(j, what)
        stopped = stopped || isequal(told(j, what{:}), true);
        stopIf(stopped)
    end
end

function out = nextToEachOther(pool, many, fcn, inputs, told, outputs)
n = numel(inputs);
[out, wrong] = deal(cell(n, max(outputs, 1)), cell(1, n));
jobs = containers.Map('KeyType', 'double', 'ValueType', 'any');
news = parallel.pool.PollableDataQueue;
flag = tempname;                                     % a file that says stop to the processes
tidy = onCleanup(@() leave(jobs, flag));
same = [gbd.calc.shared.toolbox('pde').ok, gbd.calc.shared.toolbox('simscape').ok, maxNumCompThreads];
[waiting, running, lost] = deal(1:n, [], []);
[LOOK, BEGIN] = deal(5, 120);                        % [s] between two looks at the processes; a calculation has begun by then
[pid, missed] = deal(zeros(1, n));
[sent, looked] = deal(repmat(tic, 1, n), tic);
while ~isempty(waiting) || ~isempty(running)
    if ~pool.Connected                               % all of its processes are gone
        [waiting, lost] = deal([], [lost, waiting]);
    end
    while ~isempty(waiting) && numel(running) < many
        k = waiting(1);
        jobs(k) = parfeval(pool, @there, outputs + 1, fcn, inputs{k}, k, news, flag, ~isempty(told), same);
        sent(k) = tic;
        [waiting, running] = deal(waiting(2:end), [running, k]);
    end
    [m, got] = poll(news, 0.2);
    while got
        hear(m);
        [m, got] = poll(news);
    end
    drawnow                                          % the windows stay awake
    over = running(arrayfun(@(k) ~any(strcmp(jobs(k).State, {'pending', 'queued', 'running'})), running));
    for k = over
        job = jobs(k);
        if isempty(job.Error)
            [wrong{k}, out{k, 1:outputs}] = fetchOutputs(job);
        else                                         % its process is lost
            lost(end + 1) = k; %#ok<AGROW>
        end
    end
    running = setdiff(running, over);
    if toc(looked) > LOOK                            % a pool can miss that a process is gone: it is asked for itself
        looked = tic;
        for k = running
            if pid(k) > 0
                missed(k) = (missed(k) + 1) * ~isThere(pid(k));
            end
            if missed(k) > 1 || pid(k) == 0 && toc(sent(k)) > BEGIN
                cancel(jobs(k));
                [lost, running] = deal([lost, k], setdiff(running, k));
            end
        end
    end
    bad = find(~cellfun(@isempty, wrong), 1);
    if ~isempty(bad)                                 % those behind it are of no use any more
        arrayfun(@(k) cancel(jobs(k)), running(running > bad));
        [waiting, lost, running] = deal([], [], running(running < bad));
        if isempty(running)
            rethrow(wrong{bad})
        end
    end
end
[m, got] = poll(news);
while got
    hear(m);
    [m, got] = poll(news);
end
for k = sort(lost)                                   % the memory may have been too small for them side by side
    [out{k, 1:outputs}] = called(fcn, inputs{k}, @(varargin) stopIf(~hear({k, 'step', varargin})), ~isempty(told));
end

    function on = hear(m)
        % What calculation m{1} says of its steps: false to stop. The first thing it says is its process.
        if strcmp(m{2}, 'begun')
            [pid(m{1}), on] = deal(m{3}{1}, true);
            return
        elseif isfile(flag)
            on = false;
        elseif strcmp(m{2}, 'step')
            on = ~isequal(told(m{1}, m{3}{:}), true);
        else
            try
                gbd.calc.shared.pace(m{3}{:});
                on = true;
            catch e
                if ~strcmp(e.identifier, 'gbd:stopped')
                    rethrow(e)
                end
                on = false;
            end
        end
        if ~on && ~isfile(flag)
            fclose(fopen(flag, 'w'));
        end
    end
end

function tf = isThere(pid)
% Whether the process still runs. true where this cannot be found out.
tf = true;
if ispc
    try
        System.Diagnostics.Process.GetCurrentProcess();
        try
            tf = ~System.Diagnostics.Process.GetProcessById(pid).HasExited;
        catch
            tf = false;
        end
    catch
    end
end
end

function leave(jobs, flag)
% Nothing goes on and nothing stays behind.
cellfun(@cancel, jobs.values);                       % nothing where it is over
if isfile(flag)
    delete(flag);
end
end

function varargout = there(fcn, input, k, news, flag, told, same)
% One calculation in a process of its own. The first output is its error, [] without one.
varargout = cell(1, nargout);
send(news, {k, 'begun', {feature('getpid')}});
if maxNumCompThreads ~= same(3)
    maxNumCompThreads(same(3));
end
gbd.calc.shared.toolbox('pde', same(1) == 1);
gbd.calc.shared.toolbox('simscape', same(2) == 1);
gbd.calc.shared.pace(@(i, m) say('pace', i, m));
try
    [varargout{2:nargout}] = called(fcn, input, @(varargin) stopIf(say('step', varargin{:})), told);
catch e
    varargout{1} = e;
end
gbd.calc.shared.pace([]);
gbd.calc.shared.toolbox('pde', []);
gbd.calc.shared.toolbox('simscape', []);

    function stop = say(kind, varargin)
        stop = isfile(flag);
        if ~stop
            send(news, {k, kind, varargin});
        end
    end
end

function varargout = called(fcn, input, tell, told)
if told
    [varargout{1:nargout}] = fcn(input, tell);
else
    [varargout{1:nargout}] = fcn(input);
end
end

function stopIf(tf)
if tf
    error('gbd:stopped', 'The calculation was stopped.');
end
end
