function out = simscapeProgram(file, values, t_end, limit)
%SIMSCAPEPROGRAM Run the program built from a Simscape model, without Simulink.
%   out = simscapeProgram(file, values, t_end, limit) runs file.exe (make_simscape_models) for
%   every element of the struct array values (simscapeValues) up to the time t_end of the
%   same index [s], all at the same time; out as simscapeInMatlab gives it. The program
%   reads its parameters from a MAT-file, the structure rtP of file.mat with the new
%   values, and writes its result to another; both lie in a temporary folder that is
%   removed. A program that still runs after limit seconds of the clock is stopped, so it
%   cannot hold up the app; its own time limit, a minute longer, is for an app that was
%   closed meanwhile. It runs without a window and opens no network port.
%   It needs libraries of MATLAB R2023b or of its runtime (libmat, libmx, libmwi18n,
%   libmwsl_solver_rtw and what these need), all in bin/win64 of matlabroot; that folder is
%   put on the PATH of the program alone.

folder = tempname();
mkdir(folder);
n = numel(values);
base = load([file '.mat'], 'rtP');
libraries = [fullfile(matlabroot, 'bin', 'win64') pathsep getenv('PATH')];
P = cell(1, n);
for k = 1:n
    P{k} = System.Diagnostics.Process();
end
clean = onCleanup(@() leave(P, folder));
for k = 1:n
    rtP = withValues(base.rtP, values(k)); %#ok<NASGU> saved
    save(fullfile(folder, sprintf('in%d.mat', k)), 'rtP');
    p = P{k};
    p.StartInfo.FileName = [file '.exe'];
    p.StartInfo.Arguments = sprintf('-p in%d.mat -o out%d.mat -tf %.17g -L %d', k, k, t_end(k), ceil(limit) + 60);
    p.StartInfo.WorkingDirectory = folder;
    p.StartInfo.UseShellExecute = false;
    p.StartInfo.CreateNoWindow = true;
    p.StartInfo.RedirectStandardOutput = true;
    p.StartInfo.EnvironmentVariables.Item('PATH', libraries);
end
clock = tic;
for k = 1:n
    P{k}.Start();
end
out = struct('t', cell(1, n), 'T', [], 'message', '');
for k = 1:n
    if ~P{k}.WaitForExit(int32(1000 * max(limit - toc(clock), 0)))
        out(k).message = sprintf('> %g s', limit);
        P{k}.Kill();
        P{k}.WaitForExit(5000);
        continue
    end
    said = lastLine(char(P{k}.StandardOutput.ReadToEnd()));
    result = fullfile(folder, sprintf('out%d.mat', k));
    if P{k}.ExitCode ~= 0 || ~isfile(result)
        out(k).message = sprintf('%s (%d)', said, P{k}.ExitCode);
        continue
    end
    r = load(result);
    out(k).t = r.rt_yout.time(:)';
    out(k).T = r.rt_yout.signals.values';
    if out(k).t(end) < t_end(k) * (1 - 1e-9)
        out(k).message = sprintf('%.3g s < %.3g s: %s', out(k).t(end), t_end(k), said);
    end
end
end

function rtP = withValues(rtP, v)
% The parameter structure with every parameter that v names.
for p = 1:numel(rtP.parameters)
    for m = rtP.parameters(p).map
        if isfield(v, m.Identifier)
            rtP.parameters(p).values(m.ValueIndices(1)) = v.(m.Identifier);
        end
    end
end
end

function leave(P, folder)
% End the programs that still run, then remove their folder.
for k = 1:numel(P)
    try
        if ~P{k}.HasExited
            P{k}.Kill();
            P{k}.WaitForExit(5000);
        end
    catch                           % never started: no process
    end
    P{k}.Dispose();
end
for tries = 1:20                    % Windows may hold a file of a stopped program for a moment
    if rmdir(folder, 's')
        break
    end
    pause(0.1);
end
end

function s = lastLine(said)
s = strtrim(strrep(said, char(13), ''));
s = regexprep(s, '^.*\n', '');
end
