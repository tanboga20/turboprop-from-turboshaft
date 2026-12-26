function out = simscapeInMatlab(file, links, values, t_end, limit)
%SIMSCAPEINMATLAB Run the Simscape model of a drive train in this MATLAB session.
%   out = simscapeInMatlab(file, links, values, t_end, limit) loads the model file, or
%   builds one for links (gbd.calc.torsion.simscapeModel) when file is '', runs it for every
%   element of the struct array values (simscapeValues) up to the time t_end of the same
%   index [s], each at most limit seconds of the clock, and closes it without a change. out
%   is a struct array with the times t (row, s), the torques T of the links (rows, N·m, as
%   the model gives them) and message, '' or why there are none. The files Simulink keeps
%   beside a simulation go to a temporary folder. The compiled app never comes here, so the
%   compiler is told to leave Simulink out.

%#exclude load_system close_system bdIsLoaded sim Simulink.fileGenControl Simulink.SimulationInput

folder = tempname();
mkdir(folder);
old = Simulink.fileGenControl('getConfig');
back = {old.CacheFolder, old.CodeGenFolder};
restore = onCleanup(@() leave(back, folder));
Simulink.fileGenControl('set', 'CacheFolder', folder, 'CodeGenFolder', folder);
if isempty(file)
    [~, name] = fileparts(tempname());
    name = ['torsion_' name(end - 7:end)];
    gbd.calc.torsion.simscapeModel(name, links);
    done = onCleanup(@() close_system(name, 0));
else
    [~, name] = fileparts(file);
    if ~bdIsLoaded(name)
        load_system(file);
        done = onCleanup(@() close_system(name, 0));
    end
end
in = repmat(Simulink.SimulationInput(name), 1, numel(values));
for k = 1:numel(values)
    for f = fieldnames(values)'
        in(k) = in(k).setVariable(f{1}, values(k).(f{1}), 'Workspace', name);
    end
    in(k) = in(k).setModelParameter('StopTime', sprintf('%.17g', t_end(k)), 'TimeOut', limit);
end
S = sim(in, 'UseFastRestart', 'on', 'ShowProgress', 'off', 'StopOnError', 'off', 'ShowSimulationManager', 'off');
out = struct('t', cell(1, numel(values)), 'T', [], 'message', '');
for k = 1:numel(values)
    out(k).message = firstLine(S(k).ErrorMessage);
    if isempty(out(k).message) && S(k).tout(end) < t_end(k) * (1 - 1e-9)
        out(k).message = sprintf('%.3g s < %.3g s', S(k).tout(end), t_end(k));  % stopped by its time limit
    end
    if isempty(out(k).message)
        out(k).t = S(k).tout';
        out(k).T = S(k).yout.signals.values';
    end
end
clear done
end

function s = firstLine(s)
% The first line of a message of Simulink, without its links.
s = strtrim(regexprep(regexprep(s, '<[^>]*>', ''), '\n.*$', ''));
end

function leave(back, folder)
Simulink.fileGenControl('set', 'CacheFolder', back{1}, 'CodeGenFolder', back{2});
rmdir(folder, 's');
end
