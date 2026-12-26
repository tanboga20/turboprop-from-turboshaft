function r = writePackage(root, L, opts)
%WRITEPACKAGE The production package of a design: one folder with every output, listed and checked.
%   r = gbd.prod.writePackage(root, L)
%   r = gbd.prod.writePackage(root, L, opts)
%     root   the folder the package is made in
%     L      gbd.prod.packageItems
%     opts   every field optional: lang 'tr' (default) or 'en'; project, the name in front of
%            the folder ('RGB'); design, the line that tells which design it is; date, a
%            datetime for the name (today); progress, f(k, n, item) before each item;
%            cancel, tf = f() asked before each item
%   The package is <project>-uretim-paketi-<yyyymmdd> (-production-package- in English), with
%   -01, -02, ... behind it when there is such a folder: nothing is ever written over. It
%   always has the six folders CAD, Resimler, Aktarım, Excel, Raporlar and Üretim, and beside
%   them
%     icindekiler.csv   a row for every file and for everything that is not in it, with the
%                       reason (the form is that of gbd.prod.checkPackage)
%     OKU_BENI.txt, README.txt   what the package is and what is missing, in both languages
%   An item that cannot be written is listed as not written with the reason, the others go on.
%   The package is made in a temporary folder, read back (gbd.prod.checkPackage) and then moved
%   to its place, so neither an end by the user nor an error leaves half a folder.
%   Fields of r:
%     folder      the package, '' when it was cancelled
%     rows        the rows of the list: folder, file, bytes, tool, group, state ('written' or
%                 'skipped'), reason_tr, reason_en
%     checks      gbd.prod.checkPackage of it
%     errors      the unexpected errors of items (MException), a cell row
%     cancelled   the user ended it
%   Error gbd:io:write when root takes no folder.

if nargin < 3
    opts = struct();
end
D = struct('lang', 'tr', 'project', 'RGB', 'design', '', 'date', datetime('now'), 'progress', @(varargin) [], ...
    'cancel', @() false);
for f = reshape(fieldnames(D), 1, [])
    if ~isfield(opts, f{1}) || isempty(opts.(f{1}))
        opts.(f{1}) = D.(f{1});
    end
end
lang = opts.lang;
r = struct('folder', '', 'rows', rowsOf({}), 'checks', gbd.calc.check(), 'errors', {{}}, 'cancelled', false);

work = tempname;
[ok, why] = mkdir(work);
if ~ok
    error('gbd:io:write', 'Cannot make the folder %s: %s', work, why);
end
clean = onCleanup(@() removeFolder(work));
FOLDERS = {'CAD', 'Resimler', 'Aktarım', 'Excel', 'Raporlar', 'Üretim'};
for f = FOLDERS
    mkdir(fullfile(work, f{1}));
end

n = numel(L);
for k = 1:n
    it = L(k);
    if opts.cancel()
        r.cancelled = true;
        return
    end
    opts.progress(k, n, it);
    if ~isempty(it.skip_tr)
        r.rows(end + 1) = rowOf(it, it.file, NaN, 'skipped', {it.skip_tr, it.skip_en});
        continue
    end
    folder = fullfile(work, strrep(it.folder, '/', filesep));
    before = filesBelow(folder);
    why = {'', ''};
    try
        if ~isfolder(folder)
            mkdir(folder);
        end
        target = folder;
        if ~isempty(it.file)
            target = fullfile(folder, it.file);
        end
        if isempty(it.write)
            copyfile(it.source, target, 'f');
        else
            it.write(target);
        end
    catch err
        why = gbd.calc.shared.say('package_item_failed', strrep(err.message, newline, ' '));
        r.errors{end + 1} = err;
    end
    new = setdiff(filesBelow(folder), before, 'stable');
    if ~isempty(why{1})
        cellfun(@delete, fullfile(folder, new));        % nothing half written stays
        new = {};
    end
    if isempty(new) && isempty(why{1})
        why = gbd.calc.shared.say('package_item_empty');
    end
    if isempty(new)
        r.rows(end + 1) = rowOf(it, it.file, NaN, 'skipped', why);
    end
    for f = new
        d = dir(fullfile(folder, f{1}));
        [sub, name, ext] = fileparts(f{1});
        it.folder = strjoin([{L(k).folder}, strsplit(sub, filesep)], '/');
        it.folder = regexprep(it.folder, '/$', '');
        r.rows(end + 1) = rowOf(it, [name ext], d.bytes, 'written', {'', ''});
    end
end
if opts.cancel()
    r.cancelled = true;
    return
end

% ---- a folder that stays empty says why, then the notes and the list itself
for f = FOLDERS
    in = strcmp({r.rows.folder}, f{1}) | startsWith({r.rows.folder}, [f{1} '/']);
    if ~any(in)
        it = struct('group', '', 'folder', f{1}, 'tool', '');
        r.rows(end + 1) = rowOf(it, '', NaN, 'skipped', gbd.calc.shared.say('package_folder_empty'));
    end
end
for t = {'OKU_BENI.txt', 'tr'; 'README.txt', 'en'}.'
    file = fullfile(work, t{1});
    gbd.io.writeAtomic(file, [char(65279), strrep(noteText(r.rows, opts, t{2}), newline, sprintf('\r\n'))]);
    d = dir(file);
    r.rows(end + 1) = rowOf(struct('group', '', 'folder', '', 'tool', 'reports.package'), t{1}, d.bytes, 'written', {'', ''});
end
C = [{'version', 'folder', 'file', 'bytes', 'tool', 'state', 'reason'}; cell(numel(r.rows), 7)];
for k = 1:numel(r.rows)
    q = r.rows(k);
    bytes = q.bytes;
    if isnan(bytes)
        bytes = '';
    end
    C(k + 1, :) = {1, q.folder, q.file, bytes, q.tool, gbd.ui.str(['readback_state_' q.state], lang), q.(['reason_' lang])};
end
gbd.io.writeCsv(fullfile(work, 'icindekiler.csv'), C, lang);
r.checks = gbd.prod.checkPackage(work);

% ---- to its place, under a name that is free
name = sprintf('%s-%s-%s', gbd.cad.asciiName(opts.project), gbd.ui.str('package_name', lang), char(opts.date, 'yyyyMMdd'));
target = fullfile(char(root), name);
k = 0;
while isfolder(target) || isfile(target)
    k = k + 1;
    target = fullfile(char(root), sprintf('%s-%02d', name, k));
end
[ok, why] = movefile(work, target);
if ~ok
    if isfolder(target)
        removeFolder(target);
    end
    error('gbd:io:write', 'Cannot write the package %s: %s', target, why);
end
r.folder = target;
end

function R = rowsOf(c)
R = struct('folder', c, 'file', c, 'bytes', c, 'tool', c, 'group', c, 'state', c, 'reason_tr', c, 'reason_en', c);
end

function q = rowOf(it, file, bytes, state, why)
q = struct('folder', it.folder, 'file', file, 'bytes', bytes, 'tool', it.tool, 'group', it.group, 'state', state, ...
    'reason_tr', why{1}, 'reason_en', why{2});
end

function list = filesBelow(folder)
% The files below a folder, their paths from it.
list = cell(1, 0);
if ~isfolder(folder)
    return
end
d = dir(fullfile(folder, '**', '*'));
d = d(~[d.isdir]);
root = dir(folder);
root = root(1).folder;
if ~isempty(d)
    list = reshape(erase(fullfile({d.folder}, {d.name}), [root filesep]), 1, []);
end
end

function s = noteText(rows, opts, lang)
% What the package is, what lies where and what is missing.
say = @(key, varargin) sprintf(gbd.ui.str(['package_note_' key], lang), varargin{:});
T = gbd.tools.catalog('All');
lines = {say('title', opts.project), '', say('what')};
if ~isempty(opts.design)
    lines{end + 1} = say('design', gbd.ui.prose(gbd.ui.fmtNumbers(opts.design, lang), 'plain'));
end
lines = [lines, {'', say('where')}];
for f = {'CAD', 'Resimler', 'Aktarım', 'Excel', 'Raporlar', 'Üretim'}
    in = strcmp({rows.folder}, f{1}) | startsWith({rows.folder}, [f{1} '/']);
    lines{end + 1} = say('folder', f{1}, gbd.ui.str(['package_folder_' gbd.cad.asciiName(f{1})], lang), ...
        gbd.ui.fmt(nnz(in & strcmp({rows.state}, 'written')), lang)); %#ok<AGROW>
end
gone = rows(strcmp({rows.state}, 'skipped'));
if ~isempty(gone)
    lines = [lines, {'', say('missing')}];
    for q = gone
        name = q.file;
        if isempty(name) && ~isempty(q.group)
            name = gbd.ui.str(['package_group_' q.group], lang);
        end
        page = T(strcmp({T.id}, q.tool));
        if isempty(name) && ~isempty(page)
            name = page.(['title_' lang]);
        end
        lines{end + 1} = strtrim(sprintf('- %s/ %s: %s', q.folder, name, q.(['reason_' lang]))); %#ok<AGROW>
    end
end
lines = [lines, {'', say('list'), '', gbd.ui.str('production_disclaimer', lang), ''}];
s = strjoin(lines, newline);
end

function removeFolder(folder)
if isfolder(folder)
    [~, ~] = rmdir(folder, 's');
end
end
