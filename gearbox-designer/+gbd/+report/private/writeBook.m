function writeBook(file, X, foot, page)
%WRITEBOOK Worksheets with a look of their own as an .xlsx file, without Excel.
%   writeBook(file, X, foot, page) writes the struct array X, one element per sheet:
%     name    at most 31 characters
%     cells   texts (char), numbers (finite double) and [] for an empty cell
%     style   a word per cell: head; text, number, fixed (a number with two decimals); good,
%             open, bad (states); strong before one of text, number and fixed (a total); note
%             (a text that runs over the next cells)
%     rows    the number of rows of the table; what follows are notes
%   The first row is frozen, repeats on every printed page and filters the table. A column is
%   as wide as its longest text, at most 54 characters; longer texts wrap. foot is the text at
%   the foot of every printed page, page the word before its number.
%   The parts of the file are those of ECMA-376: the content types, the relations, the
%   workbook, its styles, one table of shared texts and the sheets. Every part has the same
%   fixed time, so the same cells give the same file.

STYLES = {'plain', 'head', 'text', 'number', 'fixed', 'good', 'open', 'bad', 'strongtext', 'strongnumber', ...
    'strongfixed', 'note'};                  % the first is that of every cell not written
MAIN = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
REL = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
PACK = 'http://schemas.openxmlformats.org/package/2006/';
HEAD = ['<?xml version="1.0" encoding="UTF-8" standalone="yes"?>' newline];
n = numel(X);
texts = cell(1, 0);
for k = 1:n
    texts = [texts, reshape(X(k).cells(cellfun(@ischar, X(k).cells)), 1, [])]; %#ok<AGROW>
end
total = numel(texts);
texts = unique(texts, 'stable');
place = containers.Map(texts, 0:numel(texts) - 1);

parts = cell(0, 2);
[types, sheets, links, names] = deal('');
for k = 1:n
    parts(end + 1, :) = {sprintf('xl/worksheets/sheet%d.xml', k), [HEAD, sheet(X(k))]}; %#ok<AGROW>
    types = [types, sprintf(['<Override PartName="/xl/worksheets/sheet%d.xml" ContentType="application/' ...
        'vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'], k)]; %#ok<AGROW>
    sheets = [sheets, sprintf('<sheet name="%s" sheetId="%d" r:id="rId%d"/>', esc(X(k).name), k, k)]; %#ok<AGROW>
    links = [links, sprintf('<Relationship Id="rId%d" Type="%s/worksheet" Target="worksheets/sheet%d.xml"/>', k, REL, k)]; %#ok<AGROW>
    quoted = esc(['''' strrep(X(k).name, '''', '''''') '''']);
    names = [names, sprintf('<definedName name="_xlnm._FilterDatabase" localSheetId="%d" hidden="1">%s!$A$1:$%s$%d</definedName>', ...
        k - 1, quoted, letters(size(X(k).cells, 2)), X(k).rows), ...
        sprintf('<definedName name="_xlnm.Print_Titles" localSheetId="%d">%s!$1:$1</definedName>', k - 1, quoted)]; %#ok<AGROW>
end
for r = {'styles', 'sharedStrings'; n + 1, n + 2}
    links = [links, sprintf('<Relationship Id="rId%d" Type="%s/%s" Target="%s.xml"/>', r{2}, REL, r{1}, r{1})]; %#ok<AGROW>
end
si = cellfun(@(s) ['<si><t xml:space="preserve">' xml(s) '</t></si>'], texts, 'UniformOutput', false);
kind = 'application/vnd.openxmlformats-officedocument.spreadsheetml.';
parts = [{
    '[Content_Types].xml', [HEAD '<Types xmlns="' PACK 'content-types"><Default Extension="rels" ' ...
        'ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ' ...
        'ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="' kind 'sheet.main+xml"/>' ...
        '<Override PartName="/xl/styles.xml" ContentType="' kind 'styles+xml"/>' ...
        '<Override PartName="/xl/sharedStrings.xml" ContentType="' kind 'sharedStrings+xml"/>' types '</Types>']
    '_rels/.rels', [HEAD '<Relationships xmlns="' PACK 'relationships"><Relationship Id="rId1" Type="' REL ...
        '/officeDocument" Target="xl/workbook.xml"/></Relationships>']
    'xl/workbook.xml', [HEAD '<workbook xmlns="' MAIN '" xmlns:r="' REL '"><bookViews><workbookView/></bookViews>' ...
        '<sheets>' sheets '</sheets><definedNames>' names '</definedNames></workbook>']
    'xl/_rels/workbook.xml.rels', [HEAD '<Relationships xmlns="' PACK 'relationships">' links '</Relationships>']
    'xl/styles.xml', [HEAD styles(MAIN)]
    'xl/sharedStrings.xml', [HEAD sprintf('<sst xmlns="%s" count="%d" uniqueCount="%d">', MAIN, total, numel(texts)), ...
        [si{:}] '</sst>']}; parts];
pack(file, parts);

    function s = sheet(x)
        % One sheet: its frozen row, widths, cells, filter and print.
        [rows, cols] = size(x.cells);
        last = letters(cols);
        wide = '';
        for j = 1:cols
            wide = [wide, sprintf('<col min="%d" max="%d" width="%.1f" customWidth="1"/>', j, j, ...
                widthOf(x.cells(1:x.rows, j)))]; %#ok<AGROW>
        end
        data = cell(1, rows);
        for i = 1:rows
            line = cell(1, cols);
            for j = 1:cols
                c = x.cells{i, j};
                at = sprintf('r="%s%d" s="%d"', letters(j), i, find(strcmp(STYLES, x.style{i, j})) - 1);
                if ischar(c)
                    line{j} = sprintf('<c %s t="s"><v>%d</v></c>', at, place(c));
                elseif ~isempty(c)
                    line{j} = sprintf('<c %s><v>%.17g</v></c>', at, c);
                elseif i <= x.rows
                    line{j} = sprintf('<c %s/>', at);
                end
            end
            data{i} = sprintf('<row r="%d">%s</row>', i, [line{:}]);
        end
        s = [sprintf(['<worksheet xmlns="%s"><sheetPr><pageSetUpPr fitToPage="1"/></sheetPr>' ...
            '<dimension ref="A1:%s%d"/><sheetViews><sheetView workbookViewId="0"><pane ySplit="1" topLeftCell="A2" ' ...
            'activePane="bottomLeft" state="frozen"/></sheetView></sheetViews><sheetFormatPr defaultRowHeight="13.5"/>' ...
            '<cols>%s</cols><sheetData>'], MAIN, last, rows, wide), [data{:}], ...
            sprintf(['</sheetData><autoFilter ref="A1:%s%d"/><pageMargins left="0.4" right="0.4" top="0.5" ' ...
            'bottom="0.6" header="0.3" footer="0.3"/><pageSetup paperSize="9" orientation="landscape" fitToHeight="0"/>' ...
            '<headerFooter><oddFooter>%s</oddFooter></headerFooter></worksheet>'], last, x.rows, ...
            xml(['&L' strrep(foot, '&', '&&') '&C&A&R' page ' &P / &N']))];
    end
end

function w = widthOf(c)
% The width of a column in characters: its longest text or number, its label over two lines.
w = 8;
for k = 1:numel(c)
    n = 8;
    if ischar(c{k})
        n = numel(c{k});
        if k == 1
            n = max([ceil(n / 2) + 2, cellfun(@numel, strsplit(c{k}, ' ')) + 1]);
        end
    elseif ~isempty(c{k})
        n = min(12, numel(sprintf('%g', c{k})) + 2);
    end
    w = max(w, n);
end
w = min(w + 3, 54);
end

function s = letters(j)
% The letters of column j: A, ..., Z, AA, ...
s = '';
while j > 0
    s = [char('A' + mod(j - 1, 26)), s]; %#ok<AGROW>
    j = floor((j - 1) / 26);
end
end

function s = xml(s)
% A text for XML: escaped, without the control characters no XML holds.
s = regexprep(esc(s), '[\x00-\x08\x0B\x0C\x0E-\x1F]', '');
end

function s = styles(main)
% The looks of the cells in the order of STYLES.
fonts = {'', '<b/>', '', '<b/>', '<b/>', '<b/>'; '1D2733', 'FFFFFF', '4A5665', '16794A', '8A5A00', 'B42318'};
f = '';
for q = [fonts, {'<b/>'; '1D2733'}]
    f = [f, sprintf('<font>%s<sz val="10"/><color rgb="FF%s"/><name val="Arial"/><family val="2"/></font>', q{:})]; %#ok<AGROW>
end
look = [                                   % font, fill, number format, border and wrap, text
    0 0 0 0 0; 1 2 0 1 1; 0 0 0 1 1; 0 0 0 1 0; 0 0 4 1 0; 3 0 0 1 1; 4 0 0 1 1; 5 0 0 1 1
    6 3 0 1 1; 6 3 0 1 0; 6 3 4 1 0; 2 0 0 0 0];
x = '';
for q = look.'
    side = '';
    if q(5)
        side = 'horizontal="left" indent="1" ';
    end
    x = [x, sprintf(['<xf numFmtId="%d" fontId="%d" fillId="%d" borderId="%d" xfId="0" applyNumberFormat="1" ' ...
        'applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment %svertical="top" wrapText="%d"/></xf>'], ...
        q(3), q(1), q(2), q(4), side, q(4))]; %#ok<AGROW>
end
solid = @(c) ['<fill><patternFill patternType="solid"><fgColor rgb="FF' c '"/><bgColor indexed="64"/></patternFill></fill>'];
s = [sprintf('<styleSheet xmlns="%s"><fonts count="7">%s</fonts>', main, f), ...
    '<fills count="4"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill>', ...
    solid('1B3B63'), solid('EEF1F5'), '</fills><borders count="2"><border><left/><right/><top/><bottom/><diagonal/></border>', ...
    '<border><left/><right/><top/><bottom style="thin"><color rgb="FFC3CAD3"/></bottom><diagonal/></border></borders>', ...
    '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>', ...
    sprintf('<cellXfs count="%d">%s</cellXfs>', size(look, 1), x), ...
    '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>'];
end

function pack(file, parts)
% The parts as a ZIP file, each with the same time.
out = java.util.zip.ZipOutputStream(java.io.FileOutputStream(char(file)));
closer = onCleanup(@() out.close());
time = java.util.GregorianCalendar(2000, 0, 1).getTimeInMillis();
for k = 1:size(parts, 1)
    e = java.util.zip.ZipEntry(parts{k, 1});
    e.setTime(time);
    out.putNextEntry(e);
    bytes = typecast(unicode2native(parts{k, 2}, 'UTF-8'), 'int8');
    out.write(bytes, 0, numel(bytes));
    out.closeEntry();
end
end
