function writeXlsx(file, sheets)
%WRITEXLSX An Excel workbook with many sheets, written in one go.
%   gbd.io.writeXlsx(file, sheets) writes the .xlsx file (Excel need not be installed)
%   through gbd.io.writeAtomic, so an earlier one is replaced whole. MATLAB's writecell
%   opens and saves the workbook again for each sheet; this function writes the parts of
%   the file (ECMA-376) once, so a workbook of a hundred sheets takes a moment.
%   sheets is a struct array with the fields
%     name     the name of the sheet: at most 31 characters, without [ ] : * ? / \, no two
%              alike (Excel compares them without case)
%     top      a cell array of the rows above the data, a row per line: texts, numbers or []
%     styles   the style of each of these rows: 'title', 'note' (one text over the width of
%              the sheet, wrapped), 'head', 'unit' or 'text'
%     data     a cell row with a column each, all of one length: a vector of numbers, or a
%              cell of texts, numbers among them or not; {} for none
%     width    the widths of the columns [characters]
%     freeze   the number of rows that stay when the sheet is scrolled
%     wrap     true when the texts of the data are wrapped within their column
%     links    per row of the data the name of the sheet its first text leads to, '' for
%              none; {} for a sheet without links
%   Numbers are number cells with their full value; NaN is an empty cell. Excel has no
%   infinite number: the caller gives such a column as texts.
%   Error gbd:io:write when the file cannot be written.

n = numel(sheets);
parts = cell(n + 5, 2);
types = cell(1, n);
list = cell(1, n);
rels = cell(1, n);
for k = 1:n
    parts(k, :) = {sprintf('xl/worksheets/sheet%d.xml', k), sheetXml(sheets(k))};
    types{k} = sprintf(['<Override PartName="/xl/worksheets/sheet%d.xml" ContentType="application/vnd.' ...
        'openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'], k);
    list{k} = sprintf('<sheet name="%s" sheetId="%d" r:id="rId%d"/>', esc(sheets(k).name), k, k);
    rels{k} = sprintf('<Relationship Id="rId%d" Type="%s/worksheet" Target="worksheets/sheet%d.xml"/>', k, OFFICE(), k);
end
parts(n + 1, :) = {'[Content_Types].xml', [HEAD(), '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">', ...
    '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>', ...
    '<Default Extension="xml" ContentType="application/xml"/>', ...
    '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>', ...
    '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>', ...
    types{:}, '</Types>']};
parts(n + 2, :) = {'_rels/.rels', [HEAD(), '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">', ...
    '<Relationship Id="rId1" Type="', OFFICE(), '/officeDocument" Target="xl/workbook.xml"/></Relationships>']};
parts(n + 3, :) = {'xl/workbook.xml', [HEAD(), '<workbook ', MAIN(), ' xmlns:r="', OFFICE(), '"><sheets>', list{:}, ...
    '</sheets></workbook>']};
parts(n + 4, :) = {'xl/_rels/workbook.xml.rels', [HEAD(), ...
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">', rels{:}, ...
    sprintf('<Relationship Id="rId%d" Type="%s/styles" Target="styles.xml"/>', n + 1, OFFICE()), '</Relationships>']};
parts(n + 5, :) = {'xl/styles.xml', stylesXml()};
gbd.io.writeAtomic(file, @(tmp) zipTo(tmp, parts([n + 1:n + 5, 1:n], :)));
end

function s = HEAD()
s = ['<?xml version="1.0" encoding="UTF-8" standalone="yes"?>' newline];
end

function s = MAIN()
s = 'xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"';
end

function s = OFFICE()
s = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
end

function s = stylesXml()
% The cell styles, by their place: 0 plain, 1 title, 2 note, 3 head, 4 unit, 5 wrapped, 6 link.
fonts = {'<font><sz val="11"/><name val="Calibri"/></font>', ...
    '<font><b/><sz val="14"/><name val="Calibri"/></font>', ...
    '<font><sz val="10"/><color rgb="FF5B6675"/><name val="Calibri"/></font>', ...
    '<font><b/><sz val="11"/><name val="Calibri"/></font>', ...
    '<font><u/><sz val="11"/><color rgb="FF1B5CA8"/><name val="Calibri"/></font>'};
top = '<alignment vertical="top" wrapText="1"/>';
xf = @(font, fill, border, more) sprintf(['<xf numFmtId="0" fontId="%d" fillId="%d" borderId="%d" xfId="0" ' ...
    'applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1">%s</xf>'], font, fill, border, more);
cells = {'<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>', xf(1, 0, 0, ''), xf(2, 0, 0, top), ...
    xf(3, 2, 1, top), xf(2, 0, 0, ''), xf(0, 0, 0, top), xf(4, 0, 0, top)};
s = [HEAD(), '<styleSheet ', MAIN(), '>', sprintf('<fonts count="%d">', numel(fonts)), fonts{:}, '</fonts>', ...
    '<fills count="3"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill>', ...
    '<fill><patternFill patternType="solid"><fgColor rgb="FFEEF2F7"/><bgColor indexed="64"/></patternFill></fill></fills>', ...
    '<borders count="2"><border><left/><right/><top/><bottom/><diagonal/></border>', ...
    '<border><left/><right/><top/><bottom style="thin"><color rgb="FFC5CCD6"/></bottom><diagonal/></border></borders>', ...
    '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>', ...
    sprintf('<cellXfs count="%d">', numel(cells)), cells{:}, '</cellXfs>', ...
    '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>'];
end

function s = sheetXml(sheet)
% One sheet: its frozen rows, column widths, cells, the merged notes and the links.
names = struct('title', 1, 'note', 2, 'head', 3, 'unit', 4, 'text', 0);
m = max([size(sheet.top, 2), numel(sheet.data), 1]);
n = size(sheet.top, 1);
span = max(m, find(cumsum([sheet.width, repmat(12, 1, 20)]) >= 90, 1));     % a note is at least 90 wide
top = cell(1, n);
merged = {};
for i = 1:n
    style = names.(sheet.styles{i});
    cells = cell(1, size(sheet.top, 2));
    for j = 1:numel(cells)
        cells{j} = cellXml(sheet.top{i, j}, sprintf('%s%d', column(j), i), style);
    end
    high = '';
    if style == 2
        merged{end + 1} = sprintf('<mergeCell ref="A%d:%s%d"/>', i, column(span), i); %#ok<AGROW>
        wide = sum([sheet.width(1:min(end, span)), repmat(12, 1, span - numel(sheet.width))]);
        high = sprintf(' ht="%g" customHeight="1"', min(400, 14 * max(1, ceil(1.1 * numel(sheet.top{i, 1}) / wide))));
    end
    top{i} = [sprintf('<row r="%d"%s>', i, high), cells{:}, '</row>'];
end
cols = arrayfun(@(j) sprintf('<col min="%d" max="%d" width="%g" customWidth="1"/>', j, j, sheet.width(j)), ...
    1:numel(sheet.width), 'UniformOutput', false);
pane = '';
if sheet.freeze > 0
    pane = sprintf('<pane ySplit="%d" topLeftCell="A%d" activePane="bottomLeft" state="frozen"/>', sheet.freeze, sheet.freeze + 1);
end
links = '';
for i = find(~cellfun(@isempty, sheet.links(:).'))
    links = [links, sprintf('<hyperlink ref="%s%d" location="%s" display="%s"/>', column(firstText(sheet.data)), n + i, ...
        esc(['''' strrep(sheet.links{i}, '''', '''''') '''!A1']), esc(sheet.links{i}))]; %#ok<AGROW>
end
if ~isempty(links)
    links = ['<hyperlinks>' links '</hyperlinks>'];
end
if ~isempty(merged)
    merged = [{sprintf('<mergeCells count="%d">', numel(merged))}, merged, {'</mergeCells>'}];
end
s = [HEAD(), '<worksheet ', MAIN(), '><sheetViews><sheetView workbookViewId="0">', pane, '</sheetView></sheetViews>', ...
    '<sheetFormatPr defaultRowHeight="15"/><cols>', cols{:}, '</cols><sheetData>', top{:}, dataXml(sheet, n), ...
    '</sheetData>', merged{:}, links, '</worksheet>'];
end

function s = dataXml(sheet, above)
% The rows of the data, column by column at once.
s = '';
if isempty(sheet.data) || isempty(sheet.data{1})
    return
end
n = numel(sheet.data{1});
at = string(above + (1:n).');
rows = "<row r=""" + at + """>";
plain = 0;
if sheet.wrap
    plain = 5;
end
linked = firstText(sheet.data);
for j = 1:numel(sheet.data)
    x = sheet.data{j}(:);
    ref = "<c r=""" + column(j) + at + """";
    if isnumeric(x) || islogical(x)
        cells = numberCells(ref, double(x), plain);
    else
        isNumber = cellfun(@isnumeric, x);
        value = x(isNumber);
        x(isNumber) = {''};
        x = string(x);
        style = repmat(string(plain), n, 1);
        if j == linked && ~isempty(sheet.links)
            style(~cellfun(@isempty, sheet.links(:))) = "6";
        end
        cells = ref + " s=""" + style + """ t=""inlineStr""><is><t xml:space=""preserve"">" + escAll(x) + "</t></is></c>";
        cells(strlength(x) == 0) = "";
        if any(isNumber)
            cells(isNumber) = numberCells(ref(isNumber), vertcat(value{:}), plain);
        end
    end
    rows = rows + cells;
end
s = char(join(rows + "</row>", newline, 1));
end

function cells = numberCells(ref, x, style)
% Number cells with the full value; an unknown one is no cell.
cells = ref + " s=""" + style + """><v>" + compose("%.17g", x) + "</v></c>";
cells(isnan(x)) = "";
end

function j = firstText(data)
% The first column of texts, which holds the links; 1 when there is none.
j = find(~cellfun(@(x) isnumeric(x) || islogical(x), data), 1);
if isempty(j)
    j = 1;
end
end

function s = cellXml(x, ref, style)
if isempty(x) || (isnumeric(x) && isnan(x))
    s = '';
elseif isnumeric(x)
    s = sprintf('<c r="%s" s="%d"><v>%.17g</v></c>', ref, style, x);
else
    s = sprintf('<c r="%s" s="%d" t="inlineStr"><is><t xml:space="preserve">%s</t></is></c>', ref, style, esc(x));
end
end

function c = column(j)
% The letters of column j: A, B, ..., Z, AA, ...
c = '';
while j > 0
    c = [char('A' + mod(j - 1, 26)) c]; %#ok<AGROW>
    j = floor((j - 1) / 26);
end
end

function s = esc(s)
s = char(escAll(string(s)));
end

function s = escAll(s)
% Texts for XML: its signs as references, characters it does not allow left out.
s = replace(s, ["&", "<", ">", """"], ["&amp;", "&lt;", "&gt;", "&quot;"]);
s = regexprep(s, '[\x00-\x08\x0B\x0C\x0E-\x1F]', '');
end

function zipTo(file, parts)
% The parts {name, text; ...} as a zip archive, each as UTF-8.
stream = java.util.zip.ZipOutputStream(java.io.BufferedOutputStream(java.io.FileOutputStream(file)));
closer = onCleanup(@() stream.close());
for k = 1:size(parts, 1)
    bytes = typecast(unicode2native(parts{k, 2}, 'UTF-8'), 'int8');
    stream.putNextEntry(java.util.zip.ZipEntry(parts{k, 1}));
    stream.write(bytes, 0, numel(bytes));
    stream.closeEntry();
end
end
