function file = filmOfPictures(folder, file, fps)
%FILMOFPICTURES The pictures of a folder as a film.
%   file = gbd.cad.filmOfPictures(folder, file, fps): the *.jpg of folder in the order of
%   their names, fps of them in a second, written to file ('<name>.mp4'). They are cut to what
%   is drawn on their white ground in any of them; the compass and the axes CATIA shows in the
%   right-hand corners are left out. The film is written under a temporary name first.
%   Error gbd:cad:film when the folder has no picture.

list = dir(fullfile(folder, '*.jpg'));
if isempty(list)
    error('gbd:cad:film', 'There is no picture in the folder %s.', folder);
end
[~, order] = sort({list.name});
names = fullfile(folder, {list(order).name});
drawn = false;
for k = unique(round(linspace(1, numel(names), 12)))
    I = withoutCorners(imread(names{k}));
    drawn = drawn | any(I < 243, 3);
end
rows = span(any(drawn, 2), size(drawn, 1));
cols = span(any(drawn, 1), size(drawn, 2));

[to, base] = fileparts(file);
temp = [tempname(to) '.mp4'];
clean = onCleanup(@() deleteIfThere(temp));
video = VideoWriter(temp, 'MPEG-4');
video.FrameRate = fps;
video.Quality = 90;
open(video);
for k = 1:numel(names)
    I = withoutCorners(imread(names{k}));
    writeVideo(video, I(rows, cols, :));
end
close(video);
[ok, why] = movefile(temp, fullfile(to, [base '.mp4']));
if ~ok
    error('gbd:io:write', 'The film %s could not be written: %s', file, why);
end
end

function I = withoutCorners(I)
% White over the compass (260 x 170 pixels) and the axes (110 x 90) of the CATIA window.
[h, w, ~] = size(I);
if h > 400 && w > 700
    I(1:170, w - 259:w, :) = 255;
    I(h - 89:h, w - 109:w, :) = 255;
end
end

function r = span(on, n)
% The range of what is drawn with a rim of 16 pixels, an even number of them.
r = 1:n;
if any(on)
    r = max(1, find(on, 1) - 16):min(n, find(on, 1, 'last') + 16);
end
r = r(1:end - mod(numel(r), 2));
end

function deleteIfThere(file)
if isfile(file)
    delete(file);
end
end
