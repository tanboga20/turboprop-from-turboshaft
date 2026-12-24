function [T, state] = data(name, folder)
%DATA A table of the production data, read and checked.
%   T = gbd.prod.data(name)           data/production/<name>.csv
%   T = gbd.prod.data(name, folder)   the same file of another folder (for the tests)
%
%   T has the columns of the file in their order: texts as strings, '' for an empty cell,
%   numbers as doubles, NaN for an empty cell. The files, their columns, numbers and keys
%   are those of private/dataSchema.m. Each file ends with the columns source_tr,
%   source_en, source_url and read_date, and each row is one of three (gbd.prod.basis):
%     source       a public document that was read: its https address and the date
%                  (yyyy-MM-dd) are given
%     assumption   'uygulamanın varsayımı: <neden>' / 'assumption of the app: <reason>',
%                  address and date both empty, or both given when it rests on a document
%     missing      'eksik: <neden>' / 'missing: <reason>', a value nobody publishes and
%                  the user enters; both empty
%   [T, state] = gbd.prod.data(name) also gives a text that changes when the file does.
%   A table is read once and kept for the MATLAB session until its file changes; an own file is
%   looked at once a second at most.
%   Error gbd:prod:data, naming the file, the row of the file (its first line is row 1) and
%   the column, for another header, an empty or repeated key, an empty required cell, a
%   text in a column of numbers, a word the column does not know, an operation, machine or
%   grade that its own file lacks, a condition gbd.prod.matches does not read, or a source
%   that is none of the three.

FRESH = 1;                                  % [s] an own file is not looked at again within this time
persistent tables looked
if isempty(tables)
    [tables, looked] = deal(containers.Map(), struct());
end
name = char(name);
if nargin < 2 && isfield(looked, name) && toc(looked.(name).at) < FRESH
    [T, state] = deal(looked.(name).T, looked.(name).state);
    return
end
own = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'production');
if nargin < 2
    folder = own;
end
S = dataSchema(name);
label = [name '.csv'];
if isempty(S)
    error('gbd:prod:data', '%s: not a table of the production data.', label);
end
file = fullfile(char(folder), label);
f = java.io.File(file);
if ~f.isFile()
    error('gbd:prod:data', '%s: the file is not in %s.', label, char(folder));
end
state = sprintf('%s|%d|%d', file, f.lastModified(), f.length());
if isKey(tables, state)
    T = tables(state);
    if nargin < 2
        looked.(name) = struct('T', T, 'state', state, 'at', tic);
    end
    return
end

T = readRows(file, label, S);
for c = S.numbers
    T.(c{1}) = numbersOf(T.(c{1}), label, c{1});
end
for c = setdiff([S.columns, {'source_tr', 'source_en'}], S.optional, 'stable')
    x = T.(c{1});
    if isnumeric(x)
        refuse(isnan(x), label, c{1}, 'the number is missing');
    else
        refuse(x == "", label, c{1}, 'the cell is empty');
    end
end
id = string(T.(S.key{1}));
for c = S.key(2:end)
    id = id + "/" + string(T.(c{1}));
end
[~, first] = unique(id, 'stable');
again = true(size(id));
again(first) = false;
refuse(again, label, S.key{1}, 'the key is used twice');
for w = S.words
    bad = ~arrayfun(@(s) all(ismember(strtrim(split(s, ",")), w{1}{2})), T.(w{1}{1}));
    refuse(bad & T.(w{1}{1}) ~= "", label, w{1}{1}, ['the word is none of ' strjoin(w{1}{2}, ', ')]);
end
for r = S.refers                           % {column, file, its key}
    from = folder;
    if ~isfile(fullfile(char(folder), [r{1}{2} '.csv']))
        from = own;
    end
    R = gbd.prod.data(r{1}{2}, from);
    x = T.(r{1}{1});
    refuse(x ~= "" & ~ismember(x, R.(r{1}{3})), label, r{1}{1}, ['not in ' r{1}{2} '.csv']);
end
if ismember('when', S.columns)
    for k = 1:height(T)
        try
            gbd.prod.matches(T.when(k));
        catch err
            refuse((1:height(T))' == k, label, 'when', err.message);
        end
    end
end
checkSources(T, label);
tables(state) = T;
end

function T = readRows(file, label, S)
% The cells of the file as strings, after a check of its header and the length of its rows.
columns = [S.columns, {'source_tr', 'source_en', 'source_url', 'read_date'}];
lines = readlines(file, 'Encoding', 'UTF-8', 'EmptyLineRule', 'skip');
head = strtrim(split(erase(lines(1), char(65279)), ";")).';
if ~isequal(cellstr(head), columns)
    n = min(numel(head), numel(columns));
    k = find([head(1:n) ~= string(columns(1:n)), true], 1);
    error('gbd:prod:data', '%s, row 1, column %s: the header must read %s.', label, ...
        columns{min(k, numel(columns))}, strjoin(columns, ';'));
end
cells = count(regexprep(lines(2:end), '"[^"]*"', ''), ";") + 1;
k = find(cells ~= numel(columns), 1);
if ~isempty(k)
    error('gbd:prod:data', ['%s, row %d, column %s: the row has %d cells instead of %d (a text ' ...
        'that holds a semicolon is written in double quotes).'], label, k + 1, ...
        columns{min(cells(k), numel(columns))}, cells(k), numel(columns));
end
T = gbd.lib.readLibrary(file, {});
for c = columns
    x = T.(c{1});
    x(ismissing(x)) = "";
    T.(c{1}) = strtrim(x);
end
end

function x = numbersOf(s, label, column)
% A column of numbers with a decimal point; NaN for an empty cell.
bad = s ~= "" & cellfun(@isempty, regexp(cellstr(s), '^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$', 'once'));
refuse(bad, label, column, 'not a number with a decimal point');
x = str2double(s);
end

function checkSources(T, label)
% The three kinds of rows: read, chosen (gbd.lib.ownChoice) and missing.
[tr, en, url] = deal(T.source_tr, T.source_en, T.source_url);
missing = string(gbd.prod.basis(tr)) == "missing";
[own, oneSided] = gbd.lib.ownChoice(tr, en);
refuse(oneSided & ~own & contains(tr, 'uygulamanın varsayımı', 'IgnoreCase', true), label, 'source_en', ...
    'an assumption in Turkish only (assumption of the app: ...)');
refuse(oneSided, label, 'source_tr', 'an assumption in English only (uygulamanın varsayımı: ...)');
refuse(missing & ~startsWith(en, 'missing:'), label, 'source_en', 'must start with missing: as the Turkish text');
refuse((url == "") ~= (T.read_date == ""), label, 'read_date', 'address and date must be given together');
refuse(url == "" & ~own & ~missing, label, 'source_url', ...
    'a source needs its address and the day it was read. Without one the row is an assumption or missing');
refuse(url ~= "" & missing, label, 'source_url', 'a missing value has no address');
refuse(url ~= "" & ~startsWith(url, 'https://'), label, 'source_url', 'the address must start with https://');
bad = T.read_date ~= "" & cellfun(@isempty, regexp(cellstr(T.read_date), '^\d{4}-\d{2}-\d{2}$', 'once'));
refuse(bad, label, 'read_date', 'the date must read yyyy-MM-dd');
end

function refuse(bad, label, column, why)
% The error of the first bad row.
k = find(bad, 1);
if ~isempty(k)
    error('gbd:prod:data', '%s, row %d, column %s: %s.', label, k + 1, column, why);
end
end
