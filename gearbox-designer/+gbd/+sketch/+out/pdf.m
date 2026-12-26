function pdf(file, W)
%PDF A page as a PDF file at true size, without another program.
%   gbd.sketch.out.pdf(file, W), W of gbd.sketch.out.page, writes the file whole or not at
%   all (gbd.io.writeAtomic, whose error gbd:io:write says that it could not). One page of
%   the size of the paper; a millimetre of W is 72/25.4 points in it. The lines are lines,
%   the texts are texts in Arial, whose letters used here are in the file (gbd.sketch.out.
%   font). The file asks the viewer to print it in its actual size (PrintScaling None), as
%   "fit to page" would change the scale.
%   Arcs are cubic curves of at most 45°, which leave the circle by less than 5e-6 of its
%   radius. Numbers have five decimals of a millimetre.
%   Source: ISO 32000-1:2008 (PDF 1.7) as known to the author: 7.5 file structure, 8.5 paths,
%   9.7.4 CIDFonts, 12.2 viewer preferences; not opened for this file. The tests read the
%   file back.

text = strcmp({W.items.kind}, 'text');
F = gbd.sketch.out.font([W.items(text).s]);
parts = cell(1, numel(W.items));
for k = 1:numel(parts)
    q = W.items(k);
    rgb = sprintf('%.4g %.4g %.4g ', q.rgb);
    if text(k)
        parts{k} = sprintf('BT %srg /F1 %.5f Tf %.8f %.8f %.8f %.8f %.5f %.5f Tm <%s> Tj ET\n', rgb, ...
            q.h * 2048 / 1467, cosd(q.a), sind(q.a), -sind(q.a), cosd(q.a), q.p, sprintf('%04X', F.glyph(q.s)));
    else
        parts{k} = sprintf('%sRG %.4g w [%s] 0 d\n%sS\n', rgb, q.lw, strtrim(sprintf('%.4g ', q.dash)), path(q.P));
    end
end
page = sprintf('q\n%.10f 0 0 %.10f 0 0 cm\n1 J 1 j\n%sQ\n', 72 / 25.4, 72 / 25.4, [parts{:}]);
box = W.size * 72 / 25.4;
name = W.title;
if isempty(name)
    name = 'Drawing';
end
O = {'<< /Type /Catalog /Pages 2 0 R /ViewerPreferences << /PrintScaling /None /DisplayDocTitle true >> >>'
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>'
    sprintf(['<< /Type /Page /Parent 2 0 R /MediaBox [0 0 %.5f %.5f] /Contents 4 0 R ' ...
        '/Resources << /Font << /F1 5 0 R >> >> >>'], box)
    stream(uint8(page), '')
    ['<< /Type /Font /Subtype /Type0 /BaseFont /' F.name ' /Encoding /Identity-H ' ...
        '/DescendantFonts [6 0 R] /ToUnicode 9 0 R >>']
    ['<< /Type /Font /Subtype /CIDFontType2 /BaseFont /' F.name ' /CIDSystemInfo ' ...
        '<< /Registry (Adobe) /Ordering (Identity) /Supplement 0 >> /FontDescriptor 7 0 R ' ...
        '/CIDToGIDMap /Identity /DW 1000 /W [' F.widths '] >>']
    sprintf(['<< /Type /FontDescriptor /FontName /%s /Flags 32 /FontBBox [%s] /ItalicAngle 0 ' ...
        '/Ascent %d /Descent %d /CapHeight 716 /StemV 88 /FontFile2 8 0 R >>'], F.name, ...
        strtrim(sprintf('%d ', F.box)), F.ascent, F.descent)
    stream(F.file, sprintf('/Length1 %d ', numel(F.file)))
    stream(uint8(F.unicode), '')
    ['<< /Title <FEFF' sprintf('%04X', double(name)) '> /Creator (Gearbox Designer) >>']};
out = uint8(sprintf('%%PDF-1.7\n%%%s\n', char([226 227 207 211])));
at = zeros(1, numel(O));
for k = 1:numel(O)
    at(k) = numel(out);
    out = [out, uint8(sprintf('%d 0 obj\n', k)), uint8(O{k}), uint8(sprintf('\nendobj\n'))]; %#ok<AGROW>
end
table = sprintf('%010d 00000 n \n', at);
out = [out, uint8(sprintf(['xref\n0 %d\n0000000000 65535 f \n%strailer\n<< /Size %d /Root 1 0 R /Info 10 0 R >>\n' ...
    'startxref\n%d\n%%%%EOF\n'], numel(O) + 1, table, numel(O) + 1, numel(out)))];
gbd.io.writeAtomic(file, @(tmp) writeBytes(tmp, out));
end

function s = path(P)
% The pieces as lines and curves of the page.
P = [P, zeros(size(P, 1), 1)];
s = cell(1, size(P, 1));
last = [NaN NaN];
first = last;
for k = 1:numel(s)
    p = P(k, :);
    c = '';
    if ~(norm(p(1:2) - last) <= 1e-6)
        first = p(1:2);
        c = sprintf('%.5f %.5f m\n', first);
    end
    if p(7) == 0
        c = [c, sprintf('%.5f %.5f l\n', p(3:4))]; %#ok<AGROW>
    else
        n = ceil(abs(p(9)) / 45 - 1e-9);
        a = p(8) + p(9) * (0:n).' / n;
        w = 4 / 3 * tand(p(9) / n / 4);             % the length of the handles by the radius
        q = p(5:6) + p(7) * [cosd(a), sind(a)];
        q(1, :) = p(1:2);
        q(end, :) = p(3:4);
        t = p(7) * w * [-sind(a), cosd(a)];
        c = [c, sprintf('%.5f %.5f %.5f %.5f %.5f %.5f c\n', ...
            [q(1:end - 1, :) + t(1:end - 1, :), q(2:end, :) - t(2:end, :), q(2:end, :)].')]; %#ok<AGROW>
    end
    last = p(3:4);
    if norm(last - first) <= 1e-6
        c = [c, sprintf('h\n')]; %#ok<AGROW>
        last = [NaN NaN];
    end
    s{k} = c;
end
s = [s{:}];
end

function s = stream(bytes, more)
% A stream packed with Flate, as text of one byte a character.
buffer = java.io.ByteArrayOutputStream();
packer = java.util.zip.DeflaterOutputStream(buffer);
packer.write(typecast(uint8(bytes(:)), 'int8'), 0, numel(bytes));
packer.close();
b = char(typecast(buffer.toByteArray(), 'uint8')).';
s = [sprintf('<< %s/Length %d /Filter /FlateDecode >>\nstream\n', more, numel(b)), b, sprintf('\nendstream')];
end

function writeBytes(file, bytes)
fid = fopen(file, 'w');
if fid < 0
    error('gbd:io:write', '%s cannot be written.', file);
end
closer = onCleanup(@() fclose(fid));
if fwrite(fid, bytes, 'uint8') ~= numel(bytes)
    error('gbd:io:write', '%s cannot be written.', file);
end
end
