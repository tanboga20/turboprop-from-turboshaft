function uri = pngUri(file)
%PNGURI An image file as a data URI, to stand inside a page.
%   uri = gbd.report.pngUri(file) for a PNG or JPEG file. The time and text chunks of a
%   PNG are left out (exportgraphics writes the time of the drawing and the name of the
%   software into them), so the same drawing gives the same page.

fid = fopen(file, 'r');
bytes = fread(fid, Inf, '*uint8').';
fclose(fid);
if numel(bytes) > 2 && bytes(1) == 255 && bytes(2) == 216
    uri = ['data:image/jpeg;base64,' matlab.net.base64encode(bytes)];
    return
end
keep = true(size(bytes));
k = 9;                                              % after the signature
while k + 7 <= numel(bytes)
    n = double(bytes(k:k + 3)) * [2^24; 2^16; 2^8; 1];
    if any(strcmp(char(bytes(k + 4:k + 7)), {'tIME', 'tEXt', 'zTXt', 'iTXt'}))
        keep(k:k + 11 + n) = false;                 % length, type, data and CRC
    end
    k = k + 12 + n;
end
uri = ['data:image/png;base64,' matlab.net.base64encode(bytes(keep))];
end
