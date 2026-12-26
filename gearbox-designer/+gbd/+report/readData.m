function [D, diff] = readData(file, lang, written, opts)
%READDATA Data sets read back from an Excel workbook or a CSV file of the app.
%   D = gbd.report.readData(file, lang)
%   [D, diff] = gbd.report.readData(file, lang, written)
%   [D, diff] = gbd.report.readData(..., 'MaxRows', n)
%
%   file is a workbook of gbd.report.writeData, one of its CSV files, or its CSV folder;
%   lang the language it was written in. D has a data set per sheet or file, the contents
%   left out: its title (with its calculation before it), note, headings (the same in both languages), units and data; its
%   id is made from its title. A column is of numbers when every filled cell of it is one;
%   ∞ is read as an infinite number, an empty cell as an unknown one. A workbook is read by
%   MATLAB's readcell, which drops the straight quotes a text begins with.
%   written, the data sets that were written (those marked full left out for a workbook),
%   gives the kind of each column, and diff lists what is not the same: a struct array with
%   title, column, row, written and read, empty when the file holds the same numbers
%   (relative 1e-12) and texts. A table thinned in Excel is compared with its kept rows.
%   Error gbd:report:read for a file that is no such file.

arguments
    file
    lang
    written = []
    opts.MaxRows (1, 1) double = 20000
end
lang = checkLang(lang);
file = char(file);
excel = endsWith(file, '.xlsx', 'IgnoreCase', true);
if isfolder(file)
    list = dir(fullfile(file, '*.csv'));
    names = fullfile(file, sort({list.name}));
    names = names(cellfun(@isempty, regexp(names, '[\\/]0+-[^\\/]*$', 'once')));
elseif excel && isfile(file)
    names = cellstr(sheetnames(file)).';
    names = names(2:end);
elseif isfile(file)
    names = {file};
else
    error('gbd:report:read', 'There is no file %s.', file);
end
written = reshape(written, 1, []);
if excel && ~isempty(written)
    written = written(~[written.full]);
end
D = [];
diff = struct('title', {}, 'column', {}, 'row', {}, 'written', {}, 'read', {});
for k = 1:numel(names)
    if excel
        C = readcell(file, 'Sheet', names{k}, 'UseExcel', false);
    else
        C = csvCells(names{k});
    end
    if size(C, 1) < 3
        error('gbd:report:read', '%s holds no table of the app.', names{k});
    end
    C(end + 1:4, :) = {''};                         % no units and no data
    was = [];
    if numel(written) >= k
        was = written(k);
        was.T = was.T(thinRows(was.T, excelMost(excel, opts.MaxRows)), :);
    end
    d = tableOf(C, lang, excel, was);
    D = [D, d]; %#ok<AGROW>
    if ~isempty(was)
        diff = [diff, compared(was, d, lang)]; %#ok<AGROW>
    end
end
if ~isempty(written) && numel(names) ~= numel(written)
    diff(end + 1) = struct('title', file, 'column', '', 'row', [], 'written', numel(written), 'read', numel(names));
end
end

function n = excelMost(excel, n)
if ~excel
    n = Inf;
end
end

function d = tableOf(C, lang, excel, was)
% The data set of the cells of a sheet or file.
empty = cellfun(@(c) isempty(c) || isa(c, 'missing'), C);
C(empty) = {''};
m = find(~empty(3, :), 1, 'last');
heads = cellfun(@char, C(3, 1:m), 'UniformOutput', false);
units = cellfun(@char, C(4, 1:m), 'UniformOutput', false);
T = table();
for j = 1:m
    x = C(5:end, j);
    numeric = [];
    if ~isempty(was) && width(was.T) >= j
        numeric = isnumeric(was.T.(j)) || islogical(was.T.(j));
    end
    T.(sprintf('c%d', j)) = column(x, numeric, lang, excel);
end
labels = cellfun(@(h) {h, h}, heads, 'UniformOutput', false);
title = char(C{1, 1});
d = gbd.report.dataset(matlab.lang.makeValidName(title), {title, title}, {char(C{2, 1}), char(C{2, 1})}, T, ...
    'Labels', labels, 'Units', units);
end

function v = column(x, numeric, lang, excel)
% A column of cells as numbers, or as texts when a filled cell is no number.
isNumber = cellfun(@isnumeric, x);
text = string(x(~isNumber));
if ~excel && strcmp(lang, 'tr')
    parsed = replace(text, ",", ".");
else
    parsed = text;
end
value = str2double(parsed);
value(startsWith(text, "∞")) = Inf;
value(startsWith(text, ["-∞", "−∞"])) = -Inf;
blank = strlength(text) == 0;
if isempty(numeric)
    numeric = all(blank | ~isnan(value));
    if excel                                        % a text cell of digits is a text there
        numeric = all(blank | isinf(value));
    end
end
if ~numeric
    v = cellfun(@char, cellstr(string(x)), 'UniformOutput', false);
    return
end
v = NaN(numel(x), 1);
v(isNumber) = cellfun(@double, x(isNumber));
v(~isNumber) = value;
end

function C = csvCells(file)
% The cells of a CSV file as texts.
fid = fopen(file, 'r');
bytes = fread(fid, Inf, '*uint8').';
fclose(fid);
text = native2unicode(bytes, 'UTF-8');
if ~isempty(text) && text(1) == char(65279)
    text = text(2:end);
end
lines = splitlines(string(regexprep(text, '\r\n$', '')));
quoted = contains(lines, """");
rows = cell(numel(lines), 1);
wide = max(count(lines(~quoted), ";")) + 1;
if isempty(wide)
    wide = 1;
end
for i = find(quoted).'
    t = regexp(char(lines(i)), '(?:^|;)("(?:[^"]|"")*"|[^;"]*)', 'tokens');
    t = [t{:}];
    q = startsWith(t, '"');
    t(q) = cellfun(@(s) strrep(s(2:end - 1), '""', '"'), t(q), 'UniformOutput', false);
    rows{i} = t;
    wide = max(wide, numel(t));
end
C = repmat({''}, numel(lines), wide);
even = find(~quoted & count(lines, ";") == wide - 1);
if ~isempty(even)
    parts = split(lines(even), ";", 2);
    C(even, :) = cellstr(parts);
end
for i = setdiff(1:numel(lines), even)
    t = rows{i};
    if isempty(t)
        t = cellstr(split(lines(i), ";")).';
    end
    C(i, 1:numel(t)) = t;
end
end

function T = padded(T, was, k)
% T with the empty rows at its end that a workbook does not give back, when those of the
% written table was are empty too; k the language of its texts (1 Turkish, 2 English).
n = height(was) - height(T);
if n <= 0 || width(was) ~= width(T)
    return
end
for j = 1:width(was)
    x = was.(j)(end - n + 1:end);
    if iscell(x) && iscell(x{1})
        x = cellfun(@(c) c{k}, x, 'UniformOutput', false);
    end
    if isnumeric(x) || islogical(x)
        blank = all(isnan(double(x)));
    else
        blank = all(strlength(strtrim(string(x))) == 0);
    end
    if ~blank
        return
    end
end
for j = 1:width(T)
    fill = {NaN(n, 1), repmat({''}, n, 1)};
    fill = fill{1 + iscell(T.(j))};
    column{j} = [T.(j); fill]; %#ok<AGROW>
end
P = T.Properties;
T = table(column{:}, 'VariableNames', P.VariableNames);
T = addprop(T, {'label_tr', 'label_en'}, {'variable', 'variable'});
T.Properties.VariableUnits = P.VariableUnits;
T.Properties.CustomProperties.label_tr = P.CustomProperties.label_tr;
T.Properties.CustomProperties.label_en = P.CustomProperties.label_en;
end

function diff = compared(was, d, lang)
% The cells of a read data set that are not those written.
diff = struct('title', {}, 'column', {}, 'row', {}, 'written', {}, 'read', {});
title = dataHeading(was, lang);
k = 1 + strcmp(lang, 'en');
at = @(column, row, a, b) struct('title', title, 'column', column, 'row', row, 'written', {a}, 'read', {b});
labels = was.T.Properties.CustomProperties.(['label_' lang]);
got = d.T.Properties.CustomProperties.label_tr;
if ~strcmp(title, d.title_tr)
    diff(end + 1) = at('', [], title, d.title_tr);
end
if ~isequal(labels(:), got(:)) || ~isequal(was.T.Properties.VariableUnits(:), d.T.Properties.VariableUnits(:))
    diff(end + 1) = at('', 3, strjoin(labels, '; '), strjoin(got, '; '));
    return
end
d.T = padded(d.T, was.T, k);
if height(was.T) ~= height(d.T)
    diff(end + 1) = at('', [], height(was.T), height(d.T));
    return
end
for j = 1:width(was.T)
    a = was.T.(j);
    b = d.T.(j);
    if isnumeric(a) || islogical(a)
        a = double(a);
        bad = find(~(a == b | (isnan(a) & isnan(b)) | abs(a - b) <= 1e-12 * abs(a)));
        a = num2cell(a);
        b = num2cell(b);
    else
        if iscell(a) && ~isempty(a) && iscell(a{1})
            a = cellfun(@(c) c{k}, a, 'UniformOutput', false);
        end
        a = regexprep(cellstr(a), '\s+', ' ');
        b = cellstr(b);
        bad = find(~strcmp(strtrim(a), strtrim(b)));
    end
    for i = reshape(bad, 1, [])
        diff(end + 1) = at(labels{j}, i, a{i}, b{i}); %#ok<AGROW>
    end
end
end
