function r = gdtProbe(opts)
%GDTPROBE Whether scripts can make CATIA's own tolerance frames in a drawing.
%   r = gbd.cad.drw.gdtProbe() lets the running CATIA make a small drawing with one frame in a
%   folder of its own below gbd.cad.stagingRoot, which is removed afterwards. Fields of r:
%     answered   true when the script ran to its end
%     works      true when a frame was made and read back
%     count      number of frames read back
%     error      what CATIA said, '' without an error
%     run        the gbd.cad.runScript result
%   The answer for the release at hand stands in data/cad/gdt_mode.csv (gbd.cad.drw.gdtMode): V5R19
%   has no such objects for scripts, so catdraw.vbs draws the frames.
%   opts (optional) as of gbd.cad.stagingRoot.

if nargin == 0
    opts = struct();
end
opts.job = ['gdt-probe-' char(datetime('now', 'Format', 'HHmmssSSS'))];
stage = fullfile(gbd.cad.stagingRoot(opts), opts.job);
scripts = fullfile(stage, 'Betikler');
[ok, why] = mkdir(scripts);
if ~ok
    error('gbd:io:write', 'Cannot make the folder %s: %s', scripts, why);
end
gone = onCleanup(@() rmdir(stage, 's'));
from = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), 'cad_templates');
for f = {'catlib.vbs', 'gdtprobe.wsf'}
    copyfile(fullfile(from, f{1}), scripts);
end
r = struct('answered', false, 'works', false, 'count', 0, 'error', '', 'run', []);
r.run = gbd.cad.runScript(fullfile(scripts, 'gdtprobe.wsf'), gbd.cad.rule('script_timeout_s'));
said = regexp(r.run.stdout, 'gdt;(\d+);(-?\d+);([^\r\n]*)', 'tokens', 'once');
if ~isempty(said)
    r.answered = true;
    r.count = str2double(said{1});
    r.error = strtrim(said{3});
    if ~strcmp(said{2}, '0')
        r.error = strtrim(sprintf('%s: %s', said{2}, r.error));
    end
    r.works = r.count > 0 && strcmp(said{2}, '0');
end
end
