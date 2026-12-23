function T = data(name, folder)
%DATA A table of the accessory data, read and checked.
%   T = gbd.agb.data(name)           data/agb/<name>.csv
%   T = gbd.agb.data(name, folder)   the same file of another folder (for the tests)
%
%   The tables:
%     kinds        the kinds of accessories: names, a short description, vital (the gearbox
%                  or the propeller is lost without it) and drive, 'gear' or 'electric'
%     accessories  the published accessory lists of the engines (gbd.agb.engineList)
%     pads         the standard drive pads (gbd.agb.pads)
%     faces        the faces of the pads: how deep the pilot recess is, how far the shaft ends
%                  below the face, how far the studs stand out; shape 'square' or 'round'; hole
%                  'ms3335' for a bore after the table splines, 'plain' for a spline from the end
%                  of the shaft to the depth hole_mm
%     splines      the splines of MS3335(AS): the bore in the shaft of the gearbox and the shaft of
%                  the accessory that goes into it
%     seals        radial shaft seals, one for each bearing bore: shaft, bore and width [mm]
%     rules        clearances, walls and limits of the accessory gearbox: id, value, unit
%   T has the columns of the file in their order: texts as strings, "" for an empty cell,
%   numbers as doubles, NaN for an empty cell. Units are part of the column names: N·m, kW,
%   rpm, kg, mm. Each row ends with source_tr, source_en, source_url and read_date. It rests
%   on a document that was read (https address and date yyyy-MM-dd) or is an assumption of
%   the app (address and date empty), as gbd.prod.basis tells from its Turkish text.
%   A table is read once and kept for the MATLAB session until its file changes.
%   Error gbd:agb:data, naming the file, the row (the header is row 1) and the column, for
%   another header, a repeated key, an empty required cell, a text in a column of numbers, a
%   negative number, a word the column does not know, a kind or pad that its own table lacks,
%   or a source that is neither of the two.

persistent tables
if isempty(tables)
    tables = containers.Map();
end
own = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'agb');
if nargin < 2
    folder = own;
end
name = char(name);
S = schemaOf(name);
label = [name '.csv'];
if isempty(S)
    error('gbd:agb:data', '%s: not a table of the accessory data.', label);
end
file = fullfile(char(folder), label);
f = java.io.File(file);
if ~f.isFile()
    error('gbd:agb:data', '%s: the file is not in %s.', label, char(folder));
end
key = sprintf('%s|%d|%d', file, f.lastModified(), f.length());
if isKey(tables, key)
    T = tables(key);
    return
end

T = readRows(file, label, [S.columns, {'source_tr', 'source_en', 'source_url', 'read_date'}]);
for c = S.numbers
    s = T.(c{1});
    bad = s ~= "" & cellfun(@isempty, regexp(cellstr(s), '^(\d+\.?\d*|\.\d+)$', 'once'));
    refuse(bad, label, c{1}, 'not a positive number with a decimal point');
    T.(c{1}) = str2double(s);
end
for c = [S.required, {'source_tr', 'source_en'}]
    x = T.(c{1});
    if isnumeric(x)
        refuse(isnan(x), label, c{1}, 'the number is missing');
    else
        refuse(x == "", label, c{1}, 'the cell is empty');
    end
end
id = T.(S.key{1});
for c = S.key(2:end)
    id = id + "/" + T.(c{1});
end
[~, first] = unique(id, 'stable');
again = true(size(id));
again(first) = false;
refuse(again, label, S.key{end}, 'the key is used twice');
for w = S.words                            % {column, the words it knows}
    x = string(T.(w{1}{1}));
    refuse(~ismember(x, string(w{1}{2})), label, w{1}{1}, ['the word is none of ' strjoin(string(w{1}{2}), ', ')]);
end
for r = S.refers                           % {column, table, its key}
    from = folder;
    if ~isfile(fullfile(char(folder), [r{1}{2} '.csv']))
        from = own;
    end
    R = gbd.agb.data(r{1}{2}, from);
    x = T.(r{1}{1});
    refuse(x ~= "" & ~ismember(x, R.(r{1}{3})), label, r{1}{1}, ['not in ' r{1}{2} '.csv']);
end
checkSources(T, label);
tables(key) = T;
end

function S = schemaOf(name)
% The columns before the four of the source, the numbers, the cells that must be filled, the
% key, the words of a column and the columns that point to another table.
S = struct('columns', {{}}, 'numbers', {{}}, 'required', {{}}, 'key', {{'id'}}, 'words', {{}}, 'refers', {{}});
switch name
    case 'kinds'
        S.columns = {'kind', 'name_tr', 'name_en', 'vital', 'drive', 'what_tr', 'what_en'};
        S.numbers = {'vital'};
        S.required = S.columns;
        S.key = {'kind'};
        S.words = {{'vital', {'0', '1'}}, {'drive', {'gear', 'electric'}}};
    case 'accessories'
        S.columns = {'engine', 'id', 'kind', 'name_tr', 'name_en', 'on', 'ratio', 'ref', 'n_lo', 'n_hi', ...
            'rotation', 'side', 'T_cont_Nm', 'T_over_Nm', 'T_static_Nm', 'M_over_Nm', 'pad', 'D_mm', ...
            'L_mm', 'm_kg', 'cg_mm', 'J_kgm2', 'applies_to', 'relation', 'origin'};
        S.numbers = S.columns([7, 9, 10, 13:16, 18:22]);
        S.required = S.columns([1:3, 6, 8, 11, 12, 23:25]);
        S.key = {'engine', 'id'};
        S.words = {{'on', {'rgb', 'engine'}}, {'ref', {'power', 'gas', 'prop'}}, ...
            {'rotation', {'cw', 'ccw', 'any'}}, {'side', {'rear', 'front', 'any'}}, ...
            {'relation', {'own', 'family'}}, {'origin', {'published', 'study'}}};
        S.refers = {{'kind', 'kinds', 'kind'}, {'pad', 'pads', 'id'}};
    case 'pads'
        S.columns = {'id', 'standard', 'status', 'T_Nm', 'P_kW', 'n_rpm', 'n_lo', 'n_hi', 'T_over_Nm', ...
            'T_static_Nm', 'm_max_kg', 'M_over_Nm', 'spline_z', 'spline_m_mm', 'studs', 'stud', ...
            'bolt_circle_mm', 'pilot_mm', 'outline_mm', 'use_tr', 'use_en'};
        S.numbers = S.columns([4:15, 17:19]);
        S.required = S.columns([1:3, 20, 21]);
        S.words = {{'status', {'active', 'superseded', 'inactive', 'cancelled'}}};
    case 'faces'
        S.columns = {'standard', 'shape', 'pilot_depth_mm', 'shaft_back_mm', 'stud_out_mm', 'hole', 'hole_mm'};
        S.numbers = S.columns([3:5, 7]);
        S.required = S.columns([1:4, 6]);
        S.key = {'standard'};
        S.words = {{'shape', {'square', 'round'}}, {'hole', {'ms3335', 'plain'}}};
    case 'splines'
        S.columns = {'z', 'm_mm', 'hole_mm', 'spline_end_mm', 'bore_mm', 'chamfer_mm', 'bore_len_mm', 'pilot_mm', ...
            'groove_mm', 'quill_mm', 'land_mm', 'spline_mm'};
        S.numbers = S.columns;
        S.required = S.columns;
        S.key = {'z'};
    case 'seals'
        S.columns = {'d_mm', 'D_mm', 'b_mm'};
        S.numbers = S.columns;
        S.required = S.columns;
        S.key = {'d_mm'};
    case 'rules'
        S.columns = {'id', 'value', 'unit'};
        S.numbers = {'value'};
        S.required = S.columns;
    otherwise
        S = [];
end
end

function T = readRows(file, label, columns)
% The cells of the file as strings, after a check of its header and the length of its rows.
lines = readlines(file, 'Encoding', 'UTF-8', 'EmptyLineRule', 'skip');
head = cellstr(strtrim(split(erase(lines(1), char(65279)), ";"))).';
if ~isequal(head, columns)
    n = min(numel(head), numel(columns));
    k = find([~strcmp(head(1:n), columns(1:n)), true], 1);
    error('gbd:agb:data', '%s, row 1, column %s: the header must read %s.', label, ...
        columns{min(k, numel(columns))}, strjoin(columns, ';'));
end
cells = count(regexprep(lines(2:end), '"[^"]*"', ''), ";") + 1;
k = find(cells ~= numel(columns), 1);
if ~isempty(k)
    error('gbd:agb:data', ['%s, row %d, column %s: the row has %d cells instead of %d (a text ' ...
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

function checkSources(T, label)
% A row that was read has its address and date, an assumption has neither.
assumed = strcmp(cellstr(gbd.prod.basis(T.source_tr)), 'assumption');
assumed = reshape(assumed, [], 1);
url = T.source_url;
refuse(assumed ~= contains(T.source_en, 'assumption of the app:'), label, 'source_en', ...
    'source or assumption in one language only');
refuse(assumed & url ~= "", label, 'source_url', 'an assumption has no address');
refuse(~assumed & ~startsWith(url, 'https://'), label, 'source_url', ...
    'a source needs its address, https://..., and an assumption says so');
refuse((url == "") ~= (T.read_date == ""), label, 'read_date', 'address and date must be given together');
bad = T.read_date ~= "" & cellfun(@isempty, regexp(cellstr(T.read_date), '^\d{4}-\d{2}-\d{2}$', 'once'));
refuse(bad, label, 'read_date', 'the date must read yyyy-MM-dd');
end

function refuse(bad, label, column, why)
% The error of the first bad row.
k = find(bad, 1);
if ~isempty(k)
    error('gbd:agb:data', '%s, row %d, column %s: %s.', label, k + 1, column, char(why));
end
end
