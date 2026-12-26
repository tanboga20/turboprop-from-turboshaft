function uri = dataUri(file)
%DATAURI A PNG file as a data URI, without its time and text chunks.

fid = fopen(file, 'r');
bytes = fread(fid, Inf, '*uint8').';
fclose(fid);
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
