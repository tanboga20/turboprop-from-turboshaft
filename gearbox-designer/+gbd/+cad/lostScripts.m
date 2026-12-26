function [gone, why] = lostScripts(J, files)
%LOSTSCRIPTS The scripts of a CATIA job that the app wrote and that are gone.
%   [gone, why] = gbd.cad.lostScripts(J)          looks at every script of the job J in its
%                                                 working folder (gbd.io.canRead)
%   [gone, why] = gbd.cad.lostScripts(J, files)   files, a cellstr, are known to be gone
%
%   Another program can remove or lock a script after the app has written it. Most often that is
%   a virus scanner, which takes a long script for a harmful one. The app says so and goes on
%   with the other parts. It does not write the script in another way to get past the scanner:
%   what may run on a computer is for its user to decide, or for whoever looks after it.
%
%   gone   1xK struct array: file, name_tr, name_en, what the script makes
%   why    {tr, en}: what happened, what is missing and what the user can do, {'', ''} for none.
%          Without catlib.vbs, which every script needs, it says that none of them can run

if nargin < 2
    files = [{J.scripts.file}, {J.exports.file}];
    files = files(~cellfun(@(f) gbd.io.canRead(fullfile(J.stage, 'Betikler', f)), files));
end
say = @gbd.calc.shared.say;
gone = struct('file', {}, 'name_tr', {}, 'name_en', {});
for f = reshape(unique(files, 'stable'), 1, [])
    name = nameOf(J, f{1});
    gone(end + 1) = struct('file', f{1}, 'name_tr', name{1}, 'name_en', name{2}); %#ok<AGROW>
end
why = {'', ''};
if ~gbd.io.canRead(fullfile(J.stage, 'Betikler', 'catlib.vbs'))
    why = say('cadjob_lost_library', say('cadjob_lost_todo'));
elseif ~isempty(gone)
    why = say('cadjob_lost', short({gone.file}, {gone.file}), short({gone.name_tr}, {gone.name_en}), say('cadjob_lost_todo'));
end
end

function t = short(tr, en)
% A list in both languages, its first four and how many more there are.
MOST = 4;
n = numel(tr);
t = {strjoin(tr(1:min(n, MOST)), ', '), strjoin(en(1:min(n, MOST)), ', ')};
if n > MOST
    t = gbd.calc.shared.say('cadjob_lost_more', t, n - MOST);
end
end

function name = nameOf(J, file)
% What a script makes: a part, a product, the exported files of one, or the check of those.
name = {file, file};
for kind = {'scripts', 'exports'}
    k = find(strcmp({J.(kind{1}).file}, file), 1);
    if isempty(k)
        continue
    end
    s = J.(kind{1})(k);
    p = J.plan.parts(strcmp({J.plan.parts.id}, s.partId));
    if ~isempty(p)
        name = {[p(1).partNo ' ' p(1).name_tr], [p(1).partNo ' ' p(1).name_en]};
    end
    if strcmp(kind{1}, 'exports')
        name = gbd.calc.shared.say('cadjob_lost_export', name);
    end
    return
end
if strcmp(file, 'kontrol.wsf')
    name = gbd.calc.shared.say('cadjob_lost_check');
end
end
