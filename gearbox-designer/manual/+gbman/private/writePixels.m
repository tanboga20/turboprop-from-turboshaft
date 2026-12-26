function writePixels(file, img)
%WRITEPIXELS An RGB image as a PNG file that holds its pixels and nothing else.
%   writePixels(file, img) writes img and drops the chunks of time and text imwrite adds, so
%   the same picture gives the same file.

imwrite(img, file);
fid = fopen(file, 'r');
bytes = fread(fid, Inf, '*uint8')';
fclose(fid);
keep = true(size(bytes));
k = 9;                                              % after the signature
while k + 7 <= numel(bytes)
    n = double(bytes(k:k + 3)) * [2^24; 2^16; 2^8; 1];
    keep(k:k + 11 + n) = any(strcmp(char(bytes(k + 4:k + 7)), {'IHDR', 'PLTE', 'IDAT', 'IEND'}));
    k = k + 12 + n;                                 % length, type, data and check sum
end
fid = fopen(file, 'w');
fwrite(fid, bytes(keep), 'uint8');
fclose(fid);
end
