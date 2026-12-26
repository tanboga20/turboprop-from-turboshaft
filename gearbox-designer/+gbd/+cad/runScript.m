function r = runScript(vbs, timeout_s, opts)
%RUNSCRIPT Runs a VBScript file with the 32-bit script host and waits for its end.
%   r = gbd.cad.runScript(vbs)              at most rule('script_timeout_s') seconds
%   r = gbd.cad.runScript(vbs, timeout_s)
%   r = gbd.cad.runScript(vbs, timeout_s, opts)
%
%   vbs is the file of the script, .vbs or .wsf. opts, every field optional:
%     args      a cellstr of ASCII words the script is started with (WScript.Arguments)
%     cscript   another script host instead of gbd.cad.cscriptPath() (for the tests)
%     log       a text file that gets one line per run, 'time;script;status;seconds;step'
%   Fields of r:
%     status    'ok'            the script ended with exit code 0 and no error message
%               'no_catia'      exit code 2, which the scripts give when CATIA does not answer
%               'script_error'  any other exit code, or an error message: the host ends a
%                               script that an unhandled error stopped with exit code 0
%               'timeout'       still running after timeout_s, so it was stopped
%               'no_cscript'    there is no script host, or it does not start
%               'no_script'     the file is not there or cannot be read, before the run or
%                               after one that failed: another program, most often a virus
%                               scanner, has removed or locked it (gbd.cad.lostScripts)
%     exitCode  exit code of a script that ended by itself, else NaN
%     pid       process id, NaN without a process
%     seconds   duration
%     stdout, stderr   what the script wrote, without the line ends at the end; stderr
%               holds the message of the host for an unhandled error
%     killed    true when the run was stopped here
%     step, stepNo   name and number of the step a run that is not 'ok' was in, '' and NaN
%               when the script kept none. A script Betikler\<name>.wsf of a job keeps it in
%               GeriOkuma\<name>.step beside that folder, one line 'time;number;name'
%               written before each step; a file older than the run is of an earlier one
%
%   The script runs as a process of its own (System.Diagnostics.Process) without a window.
%   Only this process is ever stopped, through its own object, never by its name: another
%   script and CATIA go on. Both outputs are read while the script runs, so that a long
%   one cannot fill the pipe and hold the script up. The host writes them in the code page
%   of the Windows console, which has the letters of its language only; its switch //U for
%   Unicode is not used, as it loses Echo and the error messages on a pipe.
%   A log that cannot be written gives the warning gbd:cad:log and nothing else.

if nargin < 2 || isempty(timeout_s)
    timeout_s = gbd.cad.rule('script_timeout_s');
end
if nargin < 3
    opts = struct();
end
if isfield(opts, 'cscript')
    exe = char(opts.cscript);
else
    exe = gbd.cad.cscriptPath();
end
vbs = strrep(char(vbs), '/', '\');         % the host takes a leading // as an option
if isempty(regexp(vbs, '^([A-Za-z]:)?\\', 'once'))
    vbs = fullfile(pwd, vbs);
end

r = struct('status', 'no_cscript', 'exitCode', NaN, 'pid', NaN, 'seconds', 0, ...
    'stdout', '', 'stderr', '', 'killed', false, 'step', '', 'stepNo', NaN);
if isfile(exe) && ~gbd.io.canRead(vbs)
    r.status = 'no_script';
elseif isfile(exe)
    begun = java.lang.System.currentTimeMillis();
    line = sprintf('//nologo "%s"', vbs);
    if isfield(opts, 'args') && ~isempty(opts.args)
        line = [line sprintf(' "%s"', opts.args{:})];
    end
    r = runProcess(r, exe, line, timeout_s);
    if strcmp(r.status, 'script_error') && ~gbd.io.canRead(vbs)
        r.status = 'no_script';
    end
    if ~any(strcmp(r.status, {'ok', 'no_cscript'}))
        [r.step, r.stepNo] = lastStep(vbs, begun);
    end
end
if isfield(opts, 'log') && ~isempty(opts.log)
    [~, name, ext] = fileparts(vbs);
    appendLine(opts.log, sprintf('%s;%s;%s;%.1f;%s', ...
        char(datetime('now', 'Format', 'yyyy-MM-dd''T''HH:mm:ss')), [name ext], r.status, r.seconds, r.step));
end
end

function r = runProcess(r, exe, args, timeout_s)
% r filled from one run of exe with args.
STOP_MS = 5000;                            % for the end of a stopped process and its output
SLICE_MS = 250;                            % of the wait: between two of them Ctrl+C is heard
clock = tic;
try
    info = System.Diagnostics.ProcessStartInfo(exe, args);
    info.UseShellExecute = false;
    info.CreateNoWindow = true;
    info.RedirectStandardOutput = true;
    info.RedirectStandardError = true;
    page = winqueryreg('HKEY_LOCAL_MACHINE', 'SYSTEM\CurrentControlSet\Control\Nls\CodePage', 'OEMCP');
    info.StandardOutputEncoding = System.Text.Encoding.GetEncoding(int32(str2double(page)));
    info.StandardErrorEncoding = info.StandardOutputEncoding;
    p = System.Diagnostics.Process.Start(info);
catch err
    r.stderr = err.message;
    return
end
closer = onCleanup(@() release(p));        % also after Ctrl+C
r.pid = double(p.Id);
out = p.StandardOutput.ReadToEndAsync();
errors = p.StandardError.ReadToEndAsync();
ended = false;
while ~ended && toc(clock) < timeout_s
    ended = p.WaitForExit(int32(SLICE_MS));
end
if ~ended
    try
        p.Kill();
        r.killed = true;
    catch                                  % it ended by itself just now
    end
    ended = p.WaitForExit(int32(STOP_MS));
end
r.seconds = toc(clock);
r.stdout = textOf(out, STOP_MS);
r.stderr = textOf(errors, STOP_MS);
if r.killed || ~ended
    r.status = 'timeout';
    return
end
r.exitCode = double(p.ExitCode);
if r.exitCode == 2
    r.status = 'no_catia';
elseif r.exitCode == 0 && isempty(r.stderr) && errors.IsCompleted
    r.status = 'ok';
else
    r.status = 'script_error';
end
end

function s = textOf(reading, wait_ms)
% The text of a finished reading, '' when the pipe stays open (a program the script has
% started still holds it).
s = '';
if reading.Wait(int32(wait_ms))
    s = deblank(char(reading.Result));
end
end

function [name, number] = lastStep(vbs, begun)
% The step the script has written down last; begun is the start of the run [ms].
name = '';
number = NaN;
[folder, script] = fileparts(vbs);
file = fullfile(fileparts(folder), 'GeriOkuma', [script '.step']);
if ~isfile(file) || java.io.File(file).lastModified() < begun - 100      % the clock's own steps
    return
end
try
    line = regexp(strtrim(fileread(file)), '^[^;\n]*;(\d+);([^\n]*)$', 'tokens', 'once');
catch                                      % another program holds it
    return
end
if ~isempty(line)
    number = str2double(line{1});
    name = strtrim(line{2});
end
end

function release(p)
% Lets go of the process; one still running is stopped, as no one waits for it any more.
try
    if ~p.HasExited
        p.Kill();
    end
catch
end
p.Dispose();
end

function appendLine(file, line)
fid = fopen(char(file), 'a', 'n', 'UTF-8');
if fid < 0
    warning('gbd:cad:log', 'The log %s cannot be written.', char(file));
    return
end
closer = onCleanup(@() fclose(fid));
fprintf(fid, '%s\n', line);
end
