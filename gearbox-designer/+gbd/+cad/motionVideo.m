function V = motionVideo(J, opts)
%MOTIONVIDEO A film of the turning gears, from the moving assembly of a CATIA job.
%   V = gbd.cad.motionVideo(J)
%   V = gbd.cad.motionVideo(J, opts)
%
%   J is a gbd.cad.writeJob output, or what job.json holds, whose moving assembly has been
%   built (gbd.cad.runJob). CATIA has to be open. Its mechanism turns the gears picture by
%   picture (gbd.cad.vbs.filmScript); the pictures are put together to
%   <J.user>\Aktarım\<project>-hareket.mp4, with -01, -02 ... when there is such a file.
%   Two pictures are X.frame_s apart (gbd.cad.motionPlan), short enough for the teeth to be
%   seen turning the right way. So the film shows a part of a turn of the propeller, V.turns.
%
%   opts, every field optional: frames, fps (rule('video_frames'), rule('video_fps')),
%   timeout_s (rule('script_timeout_s')), cscript.
%   Fields of V:
%     file        the film, '' when there is none
%     turns       turns of the propeller it shows, seconds its length
%     run         the gbd.cad.runScript result, [] when CATIA was not asked
%     reason_tr, reason_en   why there is no film and what to do, '' for a film

if nargin < 2
    opts = struct();
end
default = struct('frames', gbd.cad.rule('video_frames'), 'fps', gbd.cad.rule('video_fps'), ...
    'timeout_s', gbd.cad.rule('script_timeout_s'), 'cscript', gbd.cad.cscriptPath());
for f = fieldnames(default)'
    if ~isfield(opts, f{1}) || isempty(opts.(f{1}))
        opts.(f{1}) = default.(f{1});
    end
end
V = struct('file', '', 'turns', NaN, 'seconds', opts.frames / opts.fps, 'run', [], 'reason_tr', '', 'reason_en', '');
J = gbd.cad.stageJob(J);
why = gbd.cad.olderJob(J);
if ~isempty(why{1})
    [V.reason_tr, V.reason_en] = deal(why{:});
    return
end
A = gbd.cad.assemblyPlan(J.plan);
if ~isfield(A, 'motion') || ~isfile(fullfile(J.stage, 'CAD', [A.motion.file '.CATProduct']))
    stop('cadassembly_video_first');
    return
end
X = A.motion;
V.turns = opts.frames * X.frame_s / X.turn_s;
name = [X.file '-video'];
frames = fullfile(J.stage, 'Aktarim', name);
if isfolder(frames)
    rmdir(frames, 's');                    % pictures of an earlier film, in the working folder
end
script = addScript(J, [name '.wsf'], gbd.cad.vbs.filmScript(X, opts.frames, X.frame_s));
V.run = gbd.cad.runScript(script, opts.timeout_s, struct('cscript', opts.cscript, ...
    'log', fullfile(J.stage, 'GeriOkuma', 'run.log')));
gbd.cad.collectJob(J);                     % the report of the script
if ~strcmp(V.run.status, 'ok')
    stop('cadassembly_video_failed', gbd.calc.shared.say(['cadassembly_video_' V.run.status]));
    return
end
file = fullfile(J.user, 'Aktarım', [X.file '.mp4']);
k = 0;
while isfile(file)
    k = k + 1;
    file = fullfile(J.user, 'Aktarım', sprintf('%s-%02d.mp4', X.file, k));
end
V.file = gbd.cad.filmOfPictures(frames, file, opts.fps);
rmdir(frames, 's');

    function stop(key, varargin)
        why = gbd.calc.shared.say(key, varargin{:});
        [V.reason_tr, V.reason_en] = deal(why{:});
    end
end
