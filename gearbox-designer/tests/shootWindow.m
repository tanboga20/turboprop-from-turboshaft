function shootWindow(app, file)
%SHOOTWINDOW The app window as a PNG that says nothing of when or with what it was made.
%   shootWindow(app, file) writes the window of app (exportScreenshot) into file and drops the
%   chunks in which exportapp writes the time of the shot and the software's name (tIME, tEXt).
%   The pixel data and every other chunk stay as written.
%
%   Shared helper of studyScreenshots and make_screenshots (not a test itself).

exportScreenshot(app, file);
bytes = readBytes(file);
keep = true(size(bytes));
k = 9;                                              % after the signature
while k + 7 <= numel(bytes)
    n = double(bytes(k:k + 3)) * [2^24; 2^16; 2^8; 1];
    if any(strcmp(char(bytes(k + 4:k + 7)), {'tIME', 'tEXt', 'zTXt', 'iTXt'}))
        keep(k:k + 11 + n) = false;                 % length, type, data and CRC
    end
    k = k + 12 + n;
end
fid = fopen(file, 'w');
closer = onCleanup(@() fclose(fid));
fwrite(fid, bytes(keep), 'uint8');
end

function b = readBytes(file)
fid = fopen(file, 'r');
closer = onCleanup(@() fclose(fid));
b = fread(fid, Inf, '*uint8').';
end
