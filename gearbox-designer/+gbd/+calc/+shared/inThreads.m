function varargout = inThreads(fcn, inputs, told, needs, most)
%INTHREADS Long calculations of the core that do not need each other, on several cores within this MATLAB.
%   [a, b, ...] = gbd.calc.shared.inThreads(fcn, inputs, told, needs, most) calls
%   [a{k}, b{k}, ...] = fcn(inputs{k}, tell) for each cell of inputs. a, b, ... are cells of the size of inputs.
%   fcn calls tell(...) before each of its steps, and told(k, ...) is called here with the same values. Once told
%   returns true, tell ends with the error gbd:stopped, in every calculation, and so does inThreads. needs [MB] is
%   the most memory that one of them takes. Inf: they run here, one after the other. most is how many may run at a
%   time, any number without it.
%
%   A thread starts at once and shares the data of the app, but it knows only MATLAB itself: no Java, no figure and
%   no toolbox with a program of its own. Finite elements and Simscape therefore need gbd.calc.shared.sideBySide,
%   whose processes take half a minute to start and a gigabyte each. A calculation that ends with an error in a thread
%   runs here once more, so its result or its error is that of a run without threads.
%   Threads need a licence of the Parallel Computing Toolbox, installed or not. Without it, with little free memory and within such a thread itself
%   the calculations run one after the other. The results are the same to the last bit.
%
%   gbd.calc.shared.inThreads(m) fixes for the tests how many run at a time (1: one after the other), until
%   gbd.calc.shared.inThreads([]) releases it.

persistent fixed
if nargin == 1
    fixed = fcn;
    return
end
if nargin < 5
    most = Inf;
end
n = numel(inputs);
[out, late, stopped] = deal(cell(n, max(nargout, 1)), 1:n, false);
many = roomFor(min(n, most), needs, fixed);
if many > 1
    late = beside(nargout);
end
for k = late
    [out{k, 1:nargout}] = fcn(inputs{k}, @(varargin) here(k, varargin));
end
varargout = cell(1, nargout);
for j = 1:nargout
    varargout{j} = reshape(out(:, j), size(inputs));
end

    function here(j, what)
        stopped = stopped || isequal(told(j, what{:}), true);
        if stopped
            stop()
        end
    end

    function lost = beside(outputs)
        % Fills out, but for the calculations lost, which are to run here.
        flag = tempname;                                % a file that says stop to the threads
        news = parallel.pool.PollableDataQueue;
        same = {gbd.calc.shared.toolbox('pde').ok, gbd.calc.shared.toolbox('simscape').ok};
        jobs = containers.Map('KeyType', 'double', 'ValueType', 'any');     % a handle: the end still finds it
        [waiting, running, lost] = deal(1:n, [], []);
        tidy = onCleanup(@() leave(jobs, flag));
        while ~isempty(waiting) || ~isempty(running)
            while ~isempty(waiting) && numel(running) < many
                q = waiting(1);
                jobs(q) = parfeval(backgroundPool, @there, outputs, fcn, inputs{q}, q, news, flag, same);
                [waiting, running] = deal(waiting(2:end), [running, q]);
            end
            [m, got] = poll(news, 0.1);
            while got
                hear(m, flag);
                [m, got] = poll(news);
            end
            drawnow                                     % the windows stay awake
            over = running(arrayfun(@(q) isOver(jobs(q)), running));
            for q = over
                job = jobs(q);
                if isempty(job.Error)
                    [out{q, 1:outputs}] = fetchOutputs(job);
                else
                    lost(end + 1) = q; %#ok<AGROW>
                end
            end
            running = setdiff(running, over);
            if stopped
                waiting = [];
            end
        end
        [m, got] = poll(news);
        while got
            hear(m, flag);
            [m, got] = poll(news);
        end
        if stopped
            stop()
        end
        lost = sort(lost);
    end

    function hear(m, flag)
        if ~stopped && isequal(told(m{1}, m{2}{:}), true)
            stopped = true;
            fclose(fopen(flag, 'w'));
        end
    end
end

function many = roomFor(n, needs, fixed)
% How many calculate at a time. 1: here, one after the other.
SPARE = 500;                                            % what is left to others [MB]
many = 1;
if n < 2 || isequal(fixed, 1) || isinf(needs) || backgroundPool().NumWorkers < 2
    return
end
many = min([n, feature('numcores'), backgroundPool().NumWorkers]);
if isempty(fixed)
    try
        [~, s] = memory;
        room = s.PhysicalMemory.Available / 2^20 - SPARE;
    catch                                               % known on Windows only
        room = 0;
    end
    many = max(1, min(many, floor(room / needs)));
else
    many = min(many, fixed);
end
end

function varargout = there(fcn, input, k, news, flag, same)
% In the thread. What it calculates in turn runs one after the other.
gbd.calc.shared.inThreads(1);
gbd.calc.shared.toolbox('pde', same{1});
gbd.calc.shared.toolbox('simscape', same{2});
[varargout{1:nargout}] = fcn(input, @say);

    function say(varargin)
        if isfile(flag)
            stop()
        end
        send(news, {k, varargin});
    end
end

function tf = isOver(job)
tf = any(strcmp(job.State, {'finished', 'failed', 'unavailable'}));
end

function leave(jobs, flag)
% The end, also after an error and Ctrl+C: nothing goes on in the threads.
cellfun(@cancel, values(jobs));                         % nothing where it is over
if isfile(flag)
    delete(flag);
end
end

function stop()
error('gbd:stopped', 'The calculation was stopped.');
end
