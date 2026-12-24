function C = checkPackage(folder)
%CHECKPACKAGE A production package on disk against its list, every file read back.
%   C = gbd.prod.checkPackage(folder) reads the list of the package, icindekiler.csv in its
%   folder, and gives a check (gbd.calc.check) for the list itself, one per row of the list and
%   one per file that the list does not name. The label is the path within the package; value
%   and limit are the size found and the size listed [B]; the reason says what was found, also
%   for a file that passed.
%
%   The list (UTF-8, ';', a row of headings) has the columns
%     version   1, the version of this form
%     folder    the folder within the package, '/' between two levels, empty for the package
%     file      the name of the file; empty for a folder that stays empty
%     bytes     its size, empty for a file that was not written
%     tool      what wrote it
%     state     written or skipped, or their words in either language (readback_state_written,
%               readback_state_skipped)
%     reason    why it was not written
%   The list does not name itself; every other file has a row.
%
%   finding         a listed file is missing, has another size or cannot be read; a file is
%                   not in the list; there is no list
%   not_evaluated   the file was not written (with the reason of the list), the app has no
%                   reader for its kind (then only its presence and size are checked), or the
%                   list is of a newer version: then no file is judged at all
%   Readers by extension: .xlsx gbd.prod.readWorkbook, gbd.cad.readBom, else every sheet;
%   .csv gbd.cad.readBom, gbd.prod.readShop, else rows of equal width; .dxf gbd.cad.dxf.read; .pdf
%   gbd.report.checkPdf; .rgbproj.json gbd.project.read; .html its end; .stp .step .igs .iges
%   .stl gbd.cad.checkExport.

LIST = 'icindekiler.csv';
folder = char(folder);
C = gbd.calc.check();
file = fullfile(folder, LIST);
if ~isfile(file)
    C = add(C, LIST, 'finding', NaN, NaN, say('no_list'));
    return
end
X = csvCells(file);
HEADS = {'version', 'folder', 'file', 'bytes', 'tool', 'state', 'reason'};
if isempty(X) || ~isequal(X{1}, HEADS) || any(cellfun(@numel, X) ~= numel(HEADS))
    C = add(C, LIST, 'finding', NaN, NaN, say('list_form'));
    return
end
X = cat(1, X{2:end}, cell(0, numel(HEADS)));
version = str2double(X(:, 1));
if any(version > 1)
    C = add(C, LIST, 'not_evaluated', NaN, NaN, say('list_newer', max(version)));
    return
elseif any(version ~= 1)
    C = add(C, LIST, 'finding', NaN, NaN, say('list_form'));
    return
end
C = add(C, LIST, 'pass', NaN, NaN, say('list_read', size(X, 1)));

listed = {LIST};
for k = 1:size(X, 1)
    path = strjoin([strsplit(X{k, 2}, '/'), X(k, 3)], '/');
    path = regexprep(path, '^/|/$', '');
    if any(strcmpi(X{k, 6}, stateWords('skipped')))
        reason = {X{k, 7}, X{k, 7}};
        if isempty(X{k, 7})
            reason = say('no_reason');
        end
        C = add(C, path, 'not_evaluated', NaN, NaN, say('skipped', reason));
        continue
    end
    listed{end + 1} = path; %#ok<AGROW>
    C = judged(C, folder, path, str2double(X{k, 4}));
end
found = dir(fullfile(folder, '**', '*'));
found = found(~[found.isdir]);
root = dir(folder);
root = root(1).folder;
for f = reshape(found, 1, [])
    path = strrep(fullfile(f.folder, f.name), '\', '/');
    path = path(numel(root) + 2:end);
    if ~any(strcmpi(listed, path))
        C = add(C, path, 'finding', f.bytes, NaN, say('strange'));
    end
end
end

function C = judged(C, folder, path, bytes)
% The check of one listed file.
file = fullfile(folder, strrep(path, '/', filesep));
d = dir(file);
if ~isfile(file) || numel(d) ~= 1
    C = add(C, path, 'finding', NaN, bytes, say('missing'));
elseif isnan(bytes) || d.bytes ~= bytes
    C = add(C, path, 'finding', d.bytes, bytes, say('size', d.bytes, {unknown(bytes, 'tr'), unknown(bytes, 'en')}));
else
    try
        [state, why] = readBack(file);
    catch err
        state = 'finding';
        why = say('unreadable', err.message);
    end
    C = add(C, path, state, d.bytes, bytes, why);
end
end

function [state, why] = readBack(file)
% The file read by the reader of its kind: the state and what was found.
state = 'pass';
[~, ~, ext] = fileparts(file);
switch lower(ext)
    case '.xlsx'
        W = gbd.prod.columns();
        names = cellstr(sheetnames(file));
        if all(ismember({W.label_tr}, names)) || all(ismember({W.label_en}, names))
            gbd.prod.readWorkbook(file);
        elseif ~isBom(file)
            for k = 1:numel(names)
                readcell(file, 'Sheet', names{k});
            end
        end
        why = say('ok_sheets', numel(names));
    case '.csv'
        if isBom(file)
            why = say('ok');
            return
        end
        [price, bad] = isPriceList(file);
        if price
            why = say('ok');
            if ~isempty(bad)
                state = 'finding';
                why = {[bad(1).msg_tr ' ' bad(1).action_tr], [bad(1).msg_en ' ' bad(1).action_en]};
            end
            return
        end
        X = csvCells(file);
        wide = cellfun(@numel, X);
        odd = find(wide ~= wide(1), 1);
        if isempty(odd)
            why = say('ok_rows', numel(X));
        else
            state = 'finding';
            why = say('csv_row', odd, wide(odd), wide(1));
        end
    case '.dxf'
        why = say('ok_entities', numel(gbd.cad.dxf.read(file)));
    case '.pdf'
        r = gbd.report.checkPdf(file);
        why = {r.why_tr, r.why_en};
        if ~r.ok
            state = 'finding';
        elseif isnan(r.pages)
            state = 'not_evaluated';
        else
            why = say('ok_pages', r.pages);
        end
    case '.html'
        why = say('ok');
        if ~endsWith(strtrim(fileread(file)), '</html>', 'IgnoreCase', true)
            state = 'finding';
            why = say('html_end');
        end
    case {'.stp', '.step', '.igs', '.iges', '.stl'}
        [state, why] = exported(file);
    otherwise
        if endsWith(file, '.rgbproj.json', 'IgnoreCase', true)
            gbd.project.read(file);
            why = say('ok');
        else
            state = 'not_evaluated';
            why = say('no_reader');
        end
end
end

function yes = isBom(file)
% Whether the file is a bill of materials of the app; then it has been read.
yes = true;
try
    gbd.cad.readBom(file);
catch
    yes = false;
end
end

function [yes, bad] = isPriceList(file)
% Whether the file is the price list of a shop, and what in it could not be read. A code that
% the app does not know is no fault of the file.
yes = true;
bad = gbd.calc.warn();
try
    [~, bad] = gbd.prod.readShop(file);
    bad = bad(~strcmp({bad.code}, 'shop_unknown'));
catch
    yes = false;                           % other headings, or no such reader
end
end

function [state, why] = exported(file)
% A file CATIA exported, by the reader of the CAD package.
try
    E = gbd.cad.checkExport(file);
catch err
    if any(strcmp(err.identifier, {'MATLAB:undefinedVarOrClass', 'MATLAB:UndefinedFunction'}))
        state = 'not_evaluated';
        why = say('no_reader');
        return
    end
    rethrow(err);
end
state = E.state;
why = say('ok');
open = E.rows(~strcmp({E.rows.state}, 'pass'));
if ~isempty(open)
    why = {strjoin({open.reason_tr}, ' '), strjoin({open.reason_en}, ' ')};
end
end

function X = csvCells(file)
% The rows of a CSV file with ';' between its cells, each a row of texts.
fid = fopen(file, 'r', 'n', 'UTF-8');
text = fread(fid, [1 Inf], '*char');
fclose(fid);
text = erase(text, char(65279));
if ~endsWith(text, newline)
    text = [text newline];
end
part = regexp(text, '("(?:[^"]|"")*"|[^;\r\n]*)(;|\r?\n)', 'tokens');
part = cat(1, part{:}, cell(0, 2));
ends = [0; find(~strcmp(part(:, 2), ';'))];
quoted = startsWith(part(:, 1), '"') & strlength(part(:, 1)) > 1;
part(quoted, 1) = cellfun(@(s) strrep(s(2:end - 1), '""', '"'), part(quoted, 1), 'UniformOutput', false);
X = cell(numel(ends) - 1, 1);
for k = 1:numel(X)
    X{k} = reshape(part(ends(k) + 1:ends(k + 1), 1), 1, []);
end
end

function w = stateWords(id)
w = [{id}, gbd.calc.shared.say(['readback_state_' id])];
end

function s = unknown(x, lang)
% A size as a text, the word for an empty cell when it is not listed.
s = gbd.ui.str('readback_blank', lang);
if ~isnan(x)
    s = gbd.ui.fmt(x, lang);
end
end

function C = add(C, path, state, value, limit, why)
% One more check, numbered so that its id is used once.
C(end + 1) = gbd.calc.check(sprintf('file_%03d', numel(C)), {path, path}, state, value, limit, 'B', why);
end

function t = say(id, varargin)
t = gbd.calc.shared.say(['readback_' id], varargin{:});
end
