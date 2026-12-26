function c = probe(opts)
%PROBE Whether a running CATIA V5 answers, and what to do when it does not.
%   c = gbd.cad.probe()
%   c = gbd.cad.probe(opts)   opts.timeout_s [s], else rule('probe_timeout_s')
%
%   CATIA is never started, and no document is opened or changed. When its process
%   (CNEXT.exe) is there, cad_templates/probe.vbs asks for its version.
%   Fields of c:
%     state      'connected'    CATIA answered
%                'not_running'  no process of CATIA; no script was run
%                'no_answer'    CATIA is open but refused the connection
%                'timeout'      no answer within the time limit; the script was stopped
%                'no_cscript'   the 32-bit script host is missing or does not run
%                'no_script'    the script that asks is gone or cannot be read
%     version    'V5 R19 SP4' when connected, else ''
%     msg_tr, msg_en         what was found
%     action_tr, action_en   what to do, '' when connected
%   For the tests opts also takes cscript (a script host), running (true or false instead
%   of the look for the process) and script (another script instead of probe.vbs).

if nargin == 0
    opts = struct();
end
default = struct('timeout_s', [], 'cscript', gbd.cad.cscriptPath(), 'running', [], 'script', ...
    fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'cad_templates', 'probe.vbs'));
for f = fieldnames(default)'
    if ~isfield(opts, f{1})
        opts.(f{1}) = default.(f{1});
    end
end
if isempty(opts.timeout_s)
    opts.timeout_s = gbd.cad.rule('probe_timeout_s');
end

version = '';
if ~isfile(opts.cscript)
    [state, detail] = deal('no_cscript', {''});
elseif ~isRunning(opts.running)
    [state, detail] = deal('not_running', {});
else
    r = gbd.cad.runScript(opts.script, opts.timeout_s, struct('cscript', opts.cscript));
    answer = strsplit(r.stdout, ';');
    if strcmp(r.status, 'ok') && numel(answer) == 4 && strcmp(answer{1}, 'ok')
        version = sprintf('V%s R%s SP%s', answer{2:4});
        [state, detail] = deal('connected', {version});
    elseif strcmp(r.status, 'no_catia')
        [state, detail] = deal('no_answer', answer(end));
    elseif strcmp(r.status, 'timeout')
        [state, detail] = deal('timeout', {opts.timeout_s});
    elseif strcmp(r.status, 'no_script')
        [state, detail] = deal('no_script', {});
    else                                   % the host refused the script: its own words
        said = strtrim(regexprep([r.stdout ' ' r.stderr], '\s+', ' '));
        [state, detail] = deal('no_cscript', {[' ' said]});
    end
end
key = ['cadlink_' state];
msg = gbd.calc.shared.say(key, detail{:});
action = {'', ''};
if ~strcmp(state, 'connected')
    action = gbd.calc.shared.say([key '_action']);
end
c = struct('state', state, 'version', version, 'msg_tr', deblank(msg{1}), 'msg_en', deblank(msg{2}), ...
    'action_tr', action{1}, 'action_en', action{2});
end

function tf = isRunning(given)
% Whether there is a process of CATIA V5.
if isempty(given)
    tf = System.Diagnostics.Process.GetProcessesByName('CNEXT').Length > 0;
else
    tf = given;
end
end
