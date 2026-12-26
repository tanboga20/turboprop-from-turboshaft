function r = writeData(folder, D, lang, opts)
%WRITEDATA Data sets as one Excel workbook and as CSV files.
%   r = gbd.report.writeData(folder, D, lang)
%   r = gbd.report.writeData(folder, D, lang, 'Name', name, 'Title', {tr, en}, ...)
%
%   D is a list of data sets (gbd.report.dataset), lang 'tr' or 'en'. Written into folder:
%     <Name>.xlsx           a first sheet with the contents, then a sheet per data set
%     CSV/00-<contents>.csv, CSV/01-<title>.csv, ...    the same tables, each in a file
%   A sheet is named by its title, and by its title and calculation when the data sets are
%   of several; so are the CSV files.
%   Name is the word dataset_book of the dictionary by default; Title stands on the first
%   sheet. The contents list every data set: its number, sheet, title, what it holds, its
%   rows, where the numbers come from, the tool, its CSV file; its sheet name is a link.
%   Every sheet and every file has the title, the note, the headings, the units, then the
%   data (from row 5). Numbers are number cells with their full value; an unknown value is
%   an empty cell, an infinite one the text ∞ with its reason (gbd.ui.valueText).
%   In the CSV files the cells are separated by ';', the decimal mark is that of lang, a
%   number has fifteen digits, and the file is UTF-8 with a byte order mark.
%   Options:
%     'MaxRows'  the most rows of a sheet, 20000 by default. A longer table is thinned in
%                Excel: every k-th row, the first and last one and those with the largest
%                and smallest value of each column; its note says so. Its CSV is whole
%     'Full'     true writes the tables marked full (a whole mesh) too, only as CSV;
%                otherwise the contents say that they are not written
%     'Excel', 'Csv'   false leaves one of the two out
%   A file in CSV/ that this call did not write stays; r.others names it.
%   r has the fields file (the workbook, '' for none), folder (of the CSV files), others,
%   and items, a struct array with no, title, sheet, csv, rows, shown (rows in Excel) and
%   written. Errors gbd:report:dataset (gbd.report.validateDataset), gbd:io:write.

arguments
    folder
    D struct
    lang
    opts.Name = ''
    opts.Title (1, 2) cell = {'', ''}
    opts.MaxRows (1, 1) {mustBeInteger, mustBeGreaterThan(opts.MaxRows, 100)} = 20000
    opts.Full (1, 1) logical = false
    opts.Excel (1, 1) logical = true
    opts.Csv (1, 1) logical = true
end
lang = checkLang(lang);
gbd.report.validateDataset(D);
T = texts(lang);
D = reshape(D, 1, []);
k = 1 + strcmp(lang, 'en');
if isempty(opts.Name)
    opts.Name = T.dataset_book;
end
if isempty(opts.Title{k})
    opts.Title{k} = T.dataset_contents;
end
folder = char(folder);
r = struct('file', '', 'folder', '', 'others', {{}}, 'items', []);
items = struct('no', num2cell(1:numel(D)), 'title', {D.(['title_' lang])}, 'sheet', '', 'csv', '', ...
    'rows', cellfun(@height, {D.T}, 'UniformOutput', false), 'shown', 0, 'written', true);
names = {T.dataset_contents};
tools = {D.(['tool_' lang])};
if isscalar(unique(tools))
    tools(:) = {''};                                % one calculation: not in the names
end
together = @(c) strjoin(c(~cellfun(@isempty, c)), ', ');
digits = max(2, numel(sprintf('%d', numel(D))));
for j = 1:numel(D)
    items(j).written = ~D(j).full || (opts.Full && opts.Csv);
    if opts.Excel && ~D(j).full
        items(j).sheet = sheetName(together({items(j).title, tools{j}}), names);
        names{end + 1} = items(j).sheet; %#ok<AGROW>
    end
    if opts.Csv && items(j).written
        items(j).csv = sprintf('%0*d-%s.csv', digits, j, fileWords(together({tools{j}, items(j).title}), T));
    end
end

% ---------------------------------------------------------------- the workbook
if opts.Excel
    sheets = cell(1, numel(D));
    for j = find(~cellfun(@isempty, {items.sheet}))
        [t, note] = thinned(D(j), items(j), opts.MaxRows, lang, T);
        items(j).shown = height(t);
        sheets{j} = sheetOf(D(j), t, note, items(j).sheet, lang);
    end
    first = contentsSheet(D, items, opts, lang, T, names{1});
    r.file = fullfile(folder, [opts.Name '.xlsx']);
    gbd.io.writeXlsx(r.file, [first, sheets{:}]);
end

% ---------------------------------------------------------------- the CSV files
if opts.Csv
    r.folder = fullfile(folder, 'CSV');
    if ~isfolder(r.folder) && ~mkdir(r.folder)
        error('gbd:io:write', 'Cannot write %s: its folder takes no folder.', r.folder);
    end
    contents = [sprintf('%0*d-', digits, 0) fileWords(T.dataset_contents, T) '.csv'];
    first = contentsSheet(D, items, opts, lang, T, '');
    writeText(fullfile(r.folder, contents), first.top, first.data, lang);
    for j = find(~cellfun(@isempty, {items.csv}))
        s = sheetOf(D(j), D(j).T, D(j).(['note_' lang]), '', lang);
        writeText(fullfile(r.folder, items(j).csv), s.top, s.data, lang);
    end
    there = dir(fullfile(r.folder, '*.csv'));
    r.others = setdiff({there.name}, [{contents}, {items.csv}]);
end
r.items = items;
end

% ---------------------------------------------------------------- the sheets

function s = sheetOf(d, t, note, name, lang)
% The sheet of a data set: title, note, headings, units, data.
k = 1 + strcmp(lang, 'en');
labels = d.T.Properties.CustomProperties.(['label_' lang]);
units = d.T.Properties.VariableUnits;
data = cell(1, width(t));
wide = zeros(1, width(t));
for j = 1:width(t)
    x = t.(j);
    longest = 0;
    if iscell(x) && ~isempty(x) && iscell(x{1})
        x = cellfun(@(c) c{k}, x, 'UniformOutput', false);
    elseif islogical(x)
        x = double(x);
    end
    if isnumeric(x) && any(isinf(x))
        x = infinite(double(x), d.cause, lang);
        longest = 14;
    elseif ~isnumeric(x)
        x = regexprep(cellstr(x), '\s+', ' ');      % a line break would end a row of the CSV
        longest = max([0; cellfun(@numel, x)]);
    end
    data{j} = x;
    wide(j) = min(60, max([13, longest + 2, min(26, numel(labels{j}) + 2)]));
end
blank = repmat({[]}, 1, width(t) - 1);
s = struct('name', name, 'top', {[{dataHeading(d, lang)}, blank; {note}, blank; labels(:).'; units(:).']}, ...
    'styles', {{'title', 'note', 'head', 'unit'}}, 'data', {data}, 'width', wide, 'freeze', 4, 'wrap', ...
    max(wide) >= 60, 'links', {{}});
end

function c = infinite(x, cause, lang)
% A column with an infinite number as cells: numbers, and ∞ with its reason as text.
c = num2cell(x);
for i = find(isinf(x(:))).'
    c{i} = gbd.ui.valueText(x(i), lang, 'Cause', cause);
end
end

function s = contentsSheet(D, items, opts, lang, T, name)
% The first sheet, and the first CSV file (name '').
n = numel(D);
rows = [items.rows].';
excel = cell(n, 1);
csv = cell(n, 1);
for j = 1:n
    excel{j} = items(j).sheet;
    csv{j} = items(j).csv;
    if D(j).full && isempty(csv{j})
        csv{j} = T.dataset_not_written;
    end
    if D(j).full
        excel{j} = '';
    end
end
origin = cellfun(@(o) T.(['dataset_origin_' o]), {D.origin}, 'UniformOutput', false).';
top = {opts.Title{1 + strcmp(lang, 'en')}; T.dataset_contents_note};
heads = {T.dataset_col_no, T.dataset_col_sheet, T.dataset_col_title, T.dataset_col_note, T.dataset_col_rows, ...
    T.dataset_col_origin, T.dataset_col_tool, T.dataset_col_file};
data = {(1:n).', excel, {D.(['title_' lang])}.', {D.(['note_' lang])}.', rows, origin, {D.(['tool_' lang])}.', csv};
wide = [6, 30, 40, 70, 10, 26, 28, 44];
top = [[top, repmat({[]}, 2, numel(heads) - 1)]; heads; repmat({''}, 1, numel(heads))];
s = struct('name', name, 'top', {top}, 'styles', {{'title', 'note', 'head', 'unit'}}, 'data', {data}, 'width', wide, ...
    'freeze', 4, 'wrap', true, 'links', {excel});
end

function [t, note] = thinned(d, item, most, lang, T)
% The rows for Excel and the note, which says when rows are left out.
t = d.T;
note = d.(['note_' lang]);
keep = thinRows(t, most);
if numel(keep) == height(t)
    return
end
t = t(keep, :);
where = T.dataset_no_csv;
if ~isempty(item.csv)
    where = sprintf(T.dataset_in_csv, item.csv);
end
note = sprintf('%s %s %s', note, sprintf(T.dataset_thinned, gbd.ui.fmt(item.rows, lang), gbd.ui.fmt(numel(keep), lang)), where);
end

% ---------------------------------------------------------------- the CSV text

function writeText(file, top, data, lang)
% The rows above and the columns of the data as text, separated by ';'.
mark = '.';
if strcmp(lang, 'tr')
    mark = ',';
end
m = numel(data);
top = [top, repmat({[]}, size(top, 1), m - size(top, 2))];
lines = strings(size(top, 1), 1);
for i = 1:numel(lines)
    cells = cellfun(@(c) regexprep(char(c), '\s+', ' '), top(i, :), 'UniformOutput', false);
    lines(i) = strjoin(quoted(string(cells)), ';');
end
n = numel(data{1});
rows = strings(n, 1);
for j = 1:m
    x = data{j}(:);
    if isnumeric(x)
        cells = numbers(x, mark);
    elseif all(cellfun(@ischar, x))
        cells = quoted(string(x));
    else                                            % numbers with an ∞ among them
        isText = cellfun(@ischar, x);
        cells = strings(n, 1);
        cells(isText) = quoted(string(x(isText)));
        cells(~isText) = numbers(vertcat(x{~isText}), mark);
    end
    if j > 1
        rows = rows + ";";
    end
    rows = rows + cells;
end
text = join([lines; rows], sprintf('\r\n'), 1) + sprintf('\r\n');
bytes = [uint8([239 187 191]), unicode2native(char(text), 'UTF-8')];
gbd.io.writeAtomic(file, @(tmp) writeBytes(tmp, bytes));
end

function s = numbers(x, mark)
s = strings(size(x));
if isempty(x)
    return
end
s = replace(compose("%.15g", x), ".", mark);
s(isnan(x)) = "";
end

function s = quoted(s)
% Texts as cells of the file: in quotes when they hold a ';' or a quote.
s(ismissing(s)) = "";
k = contains(s, [";", """"]);
s(k) = """" + replace(s(k), """", """""") + """";
end

function writeBytes(file, bytes)
fid = fopen(file, 'w');
if fid < 0
    error('gbd:io:write', 'Cannot write %s.', file);
end
closer = onCleanup(@() fclose(fid));
fwrite(fid, bytes);
end

function name = fileWords(title, T)
% The title as a part of a file name: without the characters Windows does not take, at most
% 60 characters.
name = regexprep(title, '[<>:"/\\|?*\x00-\x1F]', '');
name = regexprep(strtrim(regexprep(name(1:min(end, 60)), '\s+', ' ')), '[\s.]+$', '');
if isempty(name)
    name = T.export_default_name;
end
end
