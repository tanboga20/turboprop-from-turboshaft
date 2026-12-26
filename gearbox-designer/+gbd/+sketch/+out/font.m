function F = font(text)
%FONT The letters of Arial that a text needs, as a PDF file embeds them.
%   F = gbd.sketch.out.font(text), text all texts of the page in a row. Fields:
%     name      the name of the font with the sign of a part, 'GBDRAW+ArialMT'
%     glyph     F.glyph(s): the numbers of the glyphs of a text s
%     widths    the /W array of the PDF: '3 [278] 36 [667 667]'
%     box, ascent, descent   thousandths of the font size
%     file      bytes of a TrueType file with the outlines of these letters only
%     unicode   the /ToUnicode map, so that the texts can be searched and copied
%   The font is that of Windows (Fonts\arial.ttf). Its glyphs keep their numbers; the
%   outlines of the others are left empty. A letter Arial has not got shows its empty box.
%   Error gbd:sketch:font when there is no such file.
%   Source: OpenType specification, tables cmap (format 4), glyf, loca, hmtx, head, as known
%   to the author; the tests read the text back from the PDF.

persistent T
if isempty(T)
    file = fullfile(getenv('WINDIR'), 'Fonts', 'arial.ttf');
    fid = fopen(file, 'r');
    if fid < 0
        error('gbd:sketch:font', 'The font Arial is missing: %s', file);
    end
    T = tablesOf(fread(fid, [1 Inf], '*uint8'));
    fclose(fid);
end
F.glyph = @(s) T.map(min(double(s), 65535) + 1);
F.name = 'GBDRAW+ArialMT';
[F.box, F.ascent, F.descent] = deal(T.box, T.ascent, T.descent);
letters = unique(double(text));
g = [0, F.glyph(char(letters))];

used = unique(g);                                   % and the parts of letters made of others
k = 1;
while k <= numel(used)
    used = [used, setdiff(partsOf(T, used(k)), used)]; %#ok<AGROW>
    k = k + 1;
end
[body, loca] = deal(cell(1, numel(used)), zeros(1, T.count + 1));
used = sort(used);
at = 0;
for k = 1:numel(used)
    body{k} = T.glyf(T.loca(used(k) + 1) + 1:T.loca(used(k) + 2));
    body{k}(end + 1:4 * ceil(end / 4)) = 0;
    loca(used(k) + 2) = numel(body{k});
end
loca = cumsum(loca);
head = T.head;
head(51:52) = [0 1];                                % long offsets
F.file = fontFile({'cvt ', T.cvt; 'fpgm', T.fpgm; 'glyf', [body{:}]; 'head', head; 'hhea', T.hhea; ...
    'hmtx', T.hmtx; 'loca', big(loca, 4); 'maxp', T.maxp; 'prep', T.prep});

[g, first] = unique(g);
rows = arrayfun(@(n) sprintf('%d [%d] ', n, round(1000 * T.advance(n + 1) / T.em)), g, 'UniformOutput', false);
F.widths = strtrim([rows{:}]);
letters = [32, letters];
pairs = arrayfun(@(k) sprintf('<%04X> <%04X>\n', g(k), letters(first(k))), 1:numel(g), 'UniformOutput', false);
pairs = pairs(g > 0);
blocks = '';
for k = 1:100:numel(pairs)
    some = pairs(k:min(end, k + 99));
    blocks = [blocks, sprintf('%d beginbfchar\n%sendbfchar\n', numel(some), [some{:}])]; %#ok<AGROW>
end
F.unicode = [sprintf(['/CIDInit /ProcSet findresource begin\n12 dict begin\nbegincmap\n/CIDSystemInfo ' ...
    '<< /Registry (Adobe) /Ordering (UCS) /Supplement 0 >> def\n/CMapName /Adobe-Identity-UCS def\n' ...
    '/CMapType 2 def\n1 begincodespacerange\n<0000> <FFFF>\nendcodespacerange\n']), blocks, ...
    sprintf('endcmap\nCMapName currentdict /CMap defineresource pop\nend\nend\n')];
end

function T = tablesOf(b)
% The tables of the font file that are needed, and the glyph of each character.
n = u16(b, 4);
for k = 0:n - 1
    row = 12 + 16 * k;
    tag = matlab.lang.makeValidName(strtrim(char(b(row + (1:4)))));
    from = u32(b, row + 8);
    T.(tag) = b(from + 1:from + u32(b, row + 12));
end
T.em = u16(T.head, 18);
T.count = u16(T.maxp, 4);
if u16(T.head, 50) == 0
    T.loca = 2 * u16(T.loca, 0:2:2 * T.count);
else
    T.loca = u32(T.loca, 0:4:4 * T.count);
end
long = u16(T.hhea, 34);
T.advance = u16(T.hmtx, 0:4:4 * (long - 1));
T.advance(end + 1:T.count) = T.advance(end);
scale = @(at) round(1000 * i16(T.head, at) / T.em);
T.box = scale([36 38 40 42]);
T.ascent = round(1000 * i16(T.hhea, 4) / T.em);
T.descent = round(1000 * i16(T.hhea, 6) / T.em);
T.map = zeros(1, 65536);
c = T.cmap;
for k = 0:u16(c, 2) - 1                             % the table for Windows, Unicode
    if u16(c, 4 + 8 * k) == 3 && u16(c, 6 + 8 * k) == 1
        s = c(u32(c, 8 + 8 * k) + 1:end);
        m = u16(s, 6) / 2;
        i = 2 * (0:m - 1);
        [last, first, delta, range] = deal(u16(s, 14 + i), u16(s, 16 + 2 * m + i), ...
            u16(s, 16 + 4 * m + i), u16(s, 16 + 6 * m + i));
        for j = 1:m
            q = first(j):min(last(j), 65534);
            if range(j) == 0
                T.map(q + 1) = mod(q + delta(j), 65536);
            else
                g = u16(s, 16 + 6 * m + i(j) + range(j) + 2 * (q - first(j)));
                T.map(q + 1) = mod(g + delta(j), 65536) .* (g > 0);
            end
        end
    end
end
end

function parts = partsOf(T, g)
% The glyphs a composite glyph is put together from.
parts = zeros(1, 0);
b = T.glyf(T.loca(g + 1) + 1:T.loca(g + 2));
if numel(b) < 12 || i16(b, 0) >= 0
    return
end
at = 10;
more = true;
while more
    flags = u16(b, at);
    parts(end + 1) = u16(b, at + 2); %#ok<AGROW>
    at = at + 6 + 2 * bitand(flags, 1);             % the shifts in words or bytes
    at = at + 2 * (bitand(flags, 8) > 0) + 4 * (bitand(flags, 64) > 0) + 8 * (bitand(flags, 128) > 0);
    more = bitand(flags, 32) > 0;
end
end

function b = fontFile(T)
% A TrueType file of the tables T {tag, bytes}, in the order of their tags.
n = size(T, 1);
low = 2 ^ floor(log2(n));
b = [0 1 0 0, big([n, 16 * low, log2(low), 16 * (n - low)], 2)];
at = 12 + 16 * n;
[rows, body] = deal(cell(1, n));
for k = 1:n
    t = double(T{k, 2});
    long = numel(t);
    t(end + 1:4 * ceil(end / 4)) = 0;
    sum1 = mod(sum(reshape(t, 4, []).' * [2 ^ 24; 2 ^ 16; 2 ^ 8; 1]), 2 ^ 32);
    rows{k} = [double(T{k, 1}), big([sum1, at, long], 4)];
    body{k} = t;
    at = at + numel(t);
end
b = uint8([b, rows{:}, body{:}]);
end

function b = big(v, n)
% Whole numbers as n bytes each, the highest first.
b = floor(mod(v(:), 256 .^ (n:-1:1)) ./ 256 .^ (n - 1:-1:0));
b = reshape(b.', 1, []);
end

function v = u16(b, at)
v = double(b(at + 1)) * 256 + double(b(at + 2));
end

function v = i16(b, at)
v = u16(b, at);
v = v - 65536 * (v > 32767);
end

function v = u32(b, at)
v = u16(b, at) * 65536 + u16(b, at + 2);
end
