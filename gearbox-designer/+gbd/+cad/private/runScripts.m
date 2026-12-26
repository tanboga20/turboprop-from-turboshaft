function [runs, stopped, reason] = runScripts(J, list, opts)
%RUNSCRIPTS Scripts of a CATIA job run one after the other.
%   [runs, stopped, reason] = runScripts(J, list, opts)
%     J      the job, its working folder in place (gbd.cad.stageJob)
%     list   struct array in the order they run: file, below J.stage\Betikler; made, a cellstr
%            of the files it makes, below J.stage; args, a cellstr the script is started with;
%            timeout_s
%     opts   progress, cancel, probe, cscript of gbd.cad.runJob, all given
%   A script whose files are all there is not run: it counts as one that found them, exit code
%   4 and the output 'exists;...'.
%     runs      gbd.cad.runScript results as far as the job came
%     stopped   '' or why it ended early (see gbd.cad.runJob)
%     reason    {tr, en}: that in words with what to do, {'', ''} otherwise. Scripts that are
%               gone (status 'no_script') do not end the job, but they are named here too
%   After a script that was stopped at its time limit the settings of CATIA it has changed are
%   put back; when CATIA does not answer, the next script of the job does it.

[runs, stopped, reason] = oneByOne(J, list, opts);
if ~isempty(runs)
    lost = strcmp({runs.status}, 'no_script');
    if any(lost)
        [~, why] = gbd.cad.lostScripts(J, {list(lost).file});
        reason = strtrim(strcat(why, {' '}, reason));
    end
end
end

function [runs, stopped, reason] = oneByOne(J, list, opts)
% The runs as far as the job comes.
runs = [];
stopped = '';
reason = {'', ''};
c = opts.probe;
if ~strcmp(c.state, 'connected')
    stopped = c.state;
    reason = {[c.msg_tr ' ' c.action_tr], [c.msg_en ' ' c.action_en]};
    return
end
if ~gbd.io.canRead(fullfile(J.stage, 'Betikler', 'catlib.vbs'))
    stopped = 'no_library';
    [~, reason] = gbd.cad.lostScripts(J);
    return
end
for k = 1:numel(list)
    s = list(k);
    if opts.cancel()
        stop('cancelled', s.file);
        return
    end
    opts.progress(k, numel(list), s.file);
    if all(isfile(fullfile(J.stage, s.made)))
        r = struct('status', 'script_error', 'exitCode', 4, 'pid', NaN, 'seconds', 0, 'stdout', ...
            ['exists;' s.made{1}], 'stderr', '', 'killed', false, 'step', '', 'stepNo', NaN);
    else
        r = gbd.cad.runScript(fullfile(J.stage, 'Betikler', s.file), s.timeout_s, struct('cscript', opts.cscript, ...
            'log', fullfile(J.stage, 'GeriOkuma', 'run.log'), 'args', {s.args}));
    end
    runs = [runs, r]; %#ok<AGROW>
    switch r.status
        case 'timeout'
            restoreSettings(J, opts.cscript);
            if strcmp(s.file, 'kontrol.wsf')
                stop('reopen', s.args{1}, s.timeout_s);
                return
            end
            step = {'', ''};
            if ~isempty(r.step)
                step = gbd.calc.shared.say('cadjob_stop_step', r.step);
            end
            stop('timeout', s.file, s.timeout_s, step);
            return
        case 'no_catia'
            stop('no_catia', s.file);
            return
        case 'no_cscript'
            c = gbd.cad.probe(struct('cscript', ''));
            stopped = 'no_cscript';
            reason = {[c.msg_tr ' ' c.action_tr], [c.msg_en ' ' c.action_en]};
            return
    end
end

    function stop(state, varargin)
        reason = gbd.calc.shared.say(['cadjob_stop_' state], varargin{:});
        stopped = state;
        if strcmp(state, 'reopen')
            stopped = 'timeout';
        end
    end
end

function restoreSettings(J, cscript)
% The settings a stopped script has left changed in CATIA, back to what they were (KeepAlerts
% and UseExportSettings of catlib.vbs note them).
if isempty(dir(fullfile(J.stage, 'GeriOkuma', '*.alerts')))
    return
end
file = fullfile(J.stage, 'Betikler', 'restore_alerts.wsf');
writeScript(file, gbd.cad.vbs.scriptFile('restore_alerts.wsf', ...
    'puts back the settings of CATIA that a stopped script has left changed', ...
    {''; 'Connect'; 'RestoreExportSettings'; 'RestoreAlerts'}));
gbd.cad.runScript(file, gbd.cad.rule('probe_timeout_s'), struct('cscript', cscript));
if isfile(file)
    delete(file);
end
end
