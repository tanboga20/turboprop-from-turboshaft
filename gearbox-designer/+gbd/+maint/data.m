function T = data(name, folder)
%DATA A table of the maintenance data, read and checked.
%   T = gbd.maint.data(name)           data/maintenance/<name>.csv
%   T = gbd.maint.data(name, folder)   the same file of another folder (for the tests)
%
%   name:
%     tasks        the jobs: id, box ('rgb' the propeller gearbox, 'agb' the accessory
%                  gearbox), per (the parts it is done on: 'box', 'bearing',
%                  'planet_roller', 'planet_plain', 'gear', 'sun_set' (the sun with its
%                  planets), 'carrier', 'shaft', 'prop_shaft' or 'input_shaft'), level ('line' on the aircraft, 'shop'), rule
%                  (where its interval comes from, gbd.maint.interval), title, when, what,
%                  why and found (what to do with what is found) in both languages, tools
%                  (ids of the file tools), time (ids of the file times, 'connector*2' for
%                  two of them; '' where no time is estimated) and people
%     published    published practice: id, task (a job or an event of gbd.maint.events),
%                  applies ('any', an interval that holds for every gearbox, or 'other', what
%                  is done on other engines, shown beside the interval only), value and
%                  value_hi (the ends of a range) with unit, text
%     tools        id, name, use
%     times        id, name, remove_min and install_min [min], estimates
%     reliability  pct [%], role ('low', 'proposed', 'example' or 'high'), text
%     torques      examples of other engines: id, item (a row of gbd.maint.torques), lo_Nm,
%                  hi_Nm, text
%     storage      steps of storage: id, when ('before', 'during' or 'after'), title, text
%     symptoms     trouble shooting: id, sign (what is seen), causes, steps
%   Texts are strings, '' for an empty cell; numbers are doubles, NaN for an empty cell.
%   Each file ends with source_tr, source_en, source_url and read_date: a public document
%   that was read has its https address and the day, any other row is an assumption of the
%   app and says so (gbd.prod.basis).
%   Error gbd:maint:data, naming the file, the row (the header is row 1) and the column.

persistent tables
if isempty(tables)
    tables = containers.Map();
end
if nargin < 2
    folder = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'maintenance');
end
[columns, numbers, optional, words] = schemaOf(char(name));
label = [char(name) '.csv'];
if isempty(columns)
    error('gbd:maint:data', '%s: not a table of the maintenance data.', label);
end
file = fullfile(char(folder), label);
f = java.io.File(file);
if ~f.isFile()
    error('gbd:maint:data', '%s: the file is not in %s.', label, char(folder));
end
key = sprintf('%s|%d|%d', file, f.lastModified(), f.length());
if isKey(tables, key)
    T = tables(key);
    return
end

source = {'source_tr', 'source_en', 'source_url', 'read_date'};
lines = readlines(file, 'Encoding', 'UTF-8');
if strtrim(erase(lines(1), char(65279))) ~= strjoin([columns, source], ';')
    error('gbd:maint:data', '%s, row 1: the header must read %s.', label, strjoin([columns, source], ';'));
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
id = string(T.(columns{1}));
[~, first] = unique(id, 'stable');
refuse(~ismember((1:numel(id)).', first), label, columns{1}, 'the key is used twice');
for w = words
    refuse(~ismember(T.(w{1}{1}), w{1}{2}), label, w{1}{1}, ['the word is none of ' strjoin(w{1}{2}, ', ')]);
end
for c = columns(endsWith(columns, '_tr'))
    other = regexprep(c{1}, '_tr$', '_en');
    refuse((T.(c{1}) == "") ~= (T.(other) == ""), label, other, 'one language only');
end
assumed = strcmp(cellstr(gbd.prod.basis(T.source_tr)), 'assumption');
refuse(assumed ~= contains(T.source_en, 'assumption of the app:'), label, 'source_en', ...
    'the two languages must both say that it is an assumption');
refuse(T.source_url == "" & ~assumed, label, 'source_url', 'a source needs its address');
refuse(T.source_url ~= "" & ~startsWith(T.source_url, 'https://'), label, 'source_url', 'the address must start with https://');
refuse((T.source_url == "") ~= (T.read_date == ""), label, 'read_date', 'address and date must be given together');
tables(key) = T;
end

function [columns, numbers, optional, words] = schemaOf(name)
% The columns before those of the source, the numbers among them, those that may be empty
% and the words a column may hold.
[numbers, optional, words] = deal({});
switch name
    case 'tasks'
        columns = {'id', 'box', 'per', 'level', 'rule', 'title_tr', 'title_en', 'when_tr', 'when_en', ...
            'what_tr', 'what_en', 'why_tr', 'why_en', 'found_tr', 'found_en', 'tools', 'time', 'people'};
        numbers = {'people'};
        optional = {'when_tr', 'when_en', 'time'};
        words = {{'box', {'rgb', 'agb'}}, {'level', {'line', 'shop'}}, ...
            {'rule', {'overhaul', 'published', 'condition', 'none'}}, ...
            {'per', {'box', 'bearing', 'planet_roller', 'planet_plain', 'gear', 'sun_set', 'carrier', ...
            'shaft', 'prop_shaft', 'input_shaft'}}};
    case 'published'
        columns = {'id', 'task', 'applies', 'value', 'value_hi', 'unit', 'text_tr', 'text_en'};
        numbers = {'value', 'value_hi'};
        optional = {'value', 'value_hi', 'unit'};
        words = {{'applies', {'any', 'other'}}};
    case 'tools'
        columns = {'id', 'name_tr', 'name_en', 'use_tr', 'use_en'};
    case 'times'
        columns = {'id', 'name_tr', 'name_en', 'remove_min', 'install_min'};
        numbers = {'remove_min', 'install_min'};
    case 'reliability'
        columns = {'pct', 'role', 'text_tr', 'text_en'};
        numbers = {'pct'};
        words = {{'role', {'low', 'proposed', 'example', 'high'}}};
    case 'torques'
        columns = {'id', 'item', 'lo_Nm', 'hi_Nm', 'text_tr', 'text_en'};
        numbers = {'lo_Nm', 'hi_Nm'};
    case 'storage'
        columns = {'id', 'when', 'title_tr', 'title_en', 'text_tr', 'text_en'};
        words = {{'when', {'before', 'during', 'after'}}};
    case 'symptoms'
        columns = {'id', 'sign_tr', 'sign_en', 'causes_tr', 'causes_en', 'steps_tr', 'steps_en'};
    otherwise
        columns = {};
end
end

function refuse(bad, label, column, why)
% The error of the first bad row.
k = find(bad, 1);
if ~isempty(k)
    error('gbd:maint:data', '%s, row %d, column %s: %s.', label, k + 1, column, why);
end
end
