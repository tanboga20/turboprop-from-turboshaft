function root = stagingRoot(opts)
%STAGINGROOT The folder the CATIA jobs run in, with ASCII letters only.
%   root = gbd.cad.stagingRoot(opts)
%
%   CATIA V5 R19 gets no path with a letter outside ASCII, so a job runs in a folder of
%   its own below the user's temporary folder and its results are copied to the user's folder
%   afterwards (gbd.cad.collectJob). The folder is <tempdir>\GearboxDesigner\cad; where the
%   name of the user is not ASCII, its short name of Windows (8.3) takes its place.
%   opts, every field optional:
%     staging     another folder instead
%     job         name of the job folder below it, counted into the length of the path
%     shortPath   the function that gives the short name of a folder (for the tests)
%   The folder is made when it is not there.
%   Error gbd:cad:staging, in both languages with what to do about it, when neither name is
%   ASCII or the path with the job folder has more than 150 characters (assumption of the app:
%   room for the names of the files below the 260 characters Windows takes).

LONGEST = 150;
default = struct('staging', fullfile(tempdir, 'GearboxDesigner', 'cad'), 'job', '', 'shortPath', @shortPath);
for f = fieldnames(default)'
    if ~isfield(opts, f{1}) || isempty(opts.(f{1}))
        opts.(f{1}) = default.(f{1});
    end
end
root = char(opts.staging);
if ~isfolder(root)
    [ok, why] = mkdir(root);
    if ~ok
        stop('cadjob_staging_closed', root, why);
    end
end
if any(root > '~')
    short = opts.shortPath(root);
    if any(short > '~')
        stop('cadjob_staging_letters', root);
    end
    root = short;
end
n = strlength(fullfile(root, char(opts.job)));
if n > LONGEST
    stop('cadjob_staging_long', root, n, LONGEST);
end
end

function p = shortPath(p)
% The 8.3 name of a folder, or its name when the drive keeps none.
fso = actxserver('Scripting.FileSystemObject');
p = fso.GetFolder(p).ShortPath;
end

function stop(key, varargin)
msg = gbd.calc.shared.say(key, varargin{:});
error('gbd:cad:staging', '%s\n%s', msg{1}, msg{2});
end
