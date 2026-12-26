function T = data(name, folder)
%DATA A table of the failure analysis, read and checked.
%   T = gbd.failure.data(name)           data/failure/<name>.csv
%   T = gbd.failure.data(name, folder)   the same file of another folder (for the tests)
%
%   name:
%     parts      the parts of a gearbox in the order of the power: id, fits (FITS), name
%     modes      the ways a part fails: id, part (of the file parts), fits, name, how (how it
%                fails), then (what happens then), notice (how it is noticed), prevent (how the
%                design prevents it), checks (ids of gbd.audit.criteria with a comma between them, ''
%                where the app calculates nothing for it), usual and worst (the usual and the worst
%                effect, of the file effects) and also (what must go wrong besides for the worst
%                effect, '' where this failure alone is enough)
%     effects    what a failure does to the propeller and the aircraft: id, level (of the file
%                levels), rank (0 for none, larger is worse), name, what
%     levels     the classes of the rules: id ('none', 'minor', 'major', 'hazardous'), name, text,
%                limit (the probability the rule allows)
%     critical   what follows for a critical part: id, title, text
%     cases      failures in service: id, modes (ids with a comma between them), title, what, learn
%     removal_rates   published removal rates and lives: id, value, value_hi, unit, name, text
%   FITS: 'all', 'planetary' (a design with a planetary stage), 'roller' or 'plain' (a planetary
%   stage whose planets run on rolling or on plain bearings).
%   name, how, title and the like stand for two columns, _tr and _en. Texts are strings, '' for an
%   empty cell; numbers are doubles, NaN for an empty cell. Each file ends with source_tr,
%   source_en, source_url and read_date: a document that was read has its https address and the
%   day, any other row is an assumption of the app and says so.
%   Error gbd:failure:data, naming the file, the row (the header is row 1) and the column.

persistent tables
if isempty(tables)
    tables = containers.Map();
end
if nargin < 2
    folder = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'failure');
end
[columns, numbers, optional, words] = schemaOf(char(name));
label = [char(name) '.csv'];
if isempty(columns)
    error('gbd:failure:data', '%s: not a table of the failure analysis.', label);
end
file = fullfile(char(folder), label);
[stamp, there] = gbd.lib.fileStamp(file);
if ~there
    error('gbd:failure:data', '%s: the file is not in %s.', label, char(folder));
end
key = [file '|' stamp];
if isKey(tables, key)
    T = tables(key);
    return
end

source = {'source_tr', 'source_en', 'source_url', 'read_date'};
lines = readlines(file, 'Encoding', 'UTF-8');
if strtrim(erase(lines(1), char(65279))) ~= strjoin([columns, source], ';')
    error('gbd:failure:data', '%s, row 1: the header must read %s.', label, strjoin([columns, source], ';'));
end
T = gbd.lib.readLibrary(file, {});
for c = [columns, source]
    x = T.(c{1});
    x(ismissing(x)) = "";
    T.(c{1}) = strtrim(x);
    refuse(T.(c{1}) == "" & ~ismember(c{1}, [optional, {'source_url', 'read_date'}]), label, c{1}, 'the cell is empty');
end
for c = numbers
    x = str2double(T.(c{1}));
    refuse(isnan(x) & T.(c{1}) ~= "", label, c{1}, 'not a number with a decimal point');
    T.(c{1}) = x;
end
[~, first] = unique(T.id, 'stable');
refuse(~ismember((1:height(T)).', first), label, 'id', 'the key is used twice');
for w = words
    refuse(~ismember(T.(w{1}{1}), w{1}{2}), label, w{1}{1}, ['the word is none of ' strjoin(w{1}{2}, ', ')]);
end
for c = columns(endsWith(columns, '_tr'))
    other = regexprep(c{1}, '_tr$', '_en');
    refuse((T.(c{1}) == "") ~= (T.(other) == ""), label, other, 'one language only');
end
[own, oneSided] = gbd.lib.ownChoice(T.source_tr, T.source_en);
refuse(oneSided, label, 'source_en', 'the two languages must both say that it is an assumption');
refuse(T.source_url == "" & ~own, label, 'source_url', 'a source needs its address');
refuse(T.source_url ~= "" & ~startsWith(T.source_url, 'https://'), label, 'source_url', 'the address must start with https://');
refuse((T.source_url == "") ~= (T.read_date == ""), label, 'read_date', 'address and date must be given together');
tables(key) = T;
end

function [columns, numbers, optional, words] = schemaOf(name)
% The columns before those of the source, the numbers among them, those that may be empty
% and the words a column may hold.
[numbers, optional, words] = deal({});
fits = {'fits', {'all', 'planetary', 'roller', 'plain'}};
switch name
    case 'parts'
        columns = {'id', 'fits', 'name_tr', 'name_en'};
        words = {fits};
    case 'modes'
        columns = {'id', 'part', 'fits', 'name_tr', 'name_en', 'how_tr', 'how_en', 'then_tr', 'then_en', ...
            'notice_tr', 'notice_en', 'prevent_tr', 'prevent_en', 'checks', 'usual', 'worst', 'also_tr', 'also_en'};
        optional = {'checks', 'also_tr', 'also_en'};
        words = {fits};
    case 'effects'
        columns = {'id', 'level', 'rank', 'name_tr', 'name_en', 'what_tr', 'what_en'};
        numbers = {'rank'};
        words = {{'level', {'none', 'minor', 'major', 'hazardous'}}};
    case 'levels'
        columns = {'id', 'name_tr', 'name_en', 'text_tr', 'text_en', 'limit_tr', 'limit_en'};
    case 'critical'
        columns = {'id', 'title_tr', 'title_en', 'text_tr', 'text_en'};
    case 'cases'
        columns = {'id', 'modes', 'title_tr', 'title_en', 'what_tr', 'what_en', 'learn_tr', 'learn_en'};
    case 'removal_rates'
        columns = {'id', 'value', 'value_hi', 'unit', 'name_tr', 'name_en', 'text_tr', 'text_en'};
        numbers = {'value', 'value_hi'};
        optional = {'value', 'value_hi'};
    otherwise
        columns = {};
end
end

function refuse(bad, label, column, why)
% The error of the first bad row.
k = find(bad, 1);
if ~isempty(k)
    error('gbd:failure:data', '%s, row %d, column %s: %s.', label, k + 1, column, why);
end
end
