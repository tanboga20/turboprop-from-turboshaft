function V = stagePictures(J, opts)
%STAGEPICTURES A picture of every step of the assembly, taken in CATIA.
%   V = gbd.cad.stagePictures(J)
%   V = gbd.cad.stagePictures(J, opts)
%     J      a job whose assembly has been built (gbd.cad.runJob); CATIA has to be open
%     opts   timeout_s (rule('script_timeout_s')), cscript; both optional
%   The pictures are J.user\Aktarım\<assembly>-asamalar\01.jpg and so on, one per step of
%   gbd.cad.assemblySequence. Those of an earlier run are replaced as a whole.
%   Fields of V:
%     files       the pictures in the order of the steps, {} when there are none
%     folder      where they lie
%     run         the gbd.cad.runScript result, [] when CATIA was not asked
%     reason_tr, reason_en   why there are none and what to do, '' otherwise

if nargin < 2
    opts = struct();
end
default = struct('timeout_s', gbd.cad.rule('script_timeout_s'), 'cscript', gbd.cad.cscriptPath());
for f = fieldnames(default)'
    if ~isfield(opts, f{1}) || isempty(opts.(f{1}))
        opts.(f{1}) = default.(f{1});
    end
end
V = struct('files', {{}}, 'folder', '', 'run', [], 'reason_tr', '', 'reason_en', '');
J = gbd.cad.stageJob(J);
why = gbd.cad.olderJob(J);
if ~isempty(why{1})
    [V.reason_tr, V.reason_en] = deal(why{:});
    return
end
P = wholePlan(J.plan);
A = gbd.cad.assemblyPlan(P);
if isempty(A) || ~isfile(fullfile(J.stage, 'CAD', [A.normal.file '.CATProduct']))
    stop('cadstage_capture_first');
    return
end
S = gbd.cad.assemblySequence(P);
name = [A.normal.file '-asamalar'];
from = fullfile(J.stage, 'Aktarim', name);
if isfolder(from)
    rmdir(from, 's');                      % those of an earlier run, in the working folder
end
[text, data] = gbd.cad.vbs.stageScript(A, S);
script = addScript(J, [name '.wsf'], text, data);
V.run = gbd.cad.runScript(script, opts.timeout_s, struct('cscript', opts.cscript, ...
    'log', fullfile(J.stage, 'GeriOkuma', 'run.log')));
gbd.cad.collectJob(J);                     % the report of the script
made = fullfile(from, compose('%02d.jpg', 1:numel(S)));
if ~strcmp(V.run.status, 'ok') || ~all(isfile(made))
    status = V.run.status;
    if strcmp(status, 'ok')
        status = 'script_error';
    end
    stop(['cadstage_capture_' status]);
    return
end
V.folder = fullfile(J.user, 'Aktarım', name);
if ~isfolder(V.folder)
    mkdir(V.folder);
end
V.files = fullfile(V.folder, compose('%02d.jpg', 1:numel(S)));
for k = 1:numel(made)
    gbd.io.writeAtomic(V.files{k}, @(tmp) copyfile(made{k}, tmp, 'f'));
end
rmdir(from, 's');

    function stop(key, varargin)
        why = gbd.calc.shared.say(key, varargin{:});
        [V.reason_tr, V.reason_en] = deal(why{:});
    end
end
