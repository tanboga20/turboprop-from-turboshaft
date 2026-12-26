function T = missingShots(folder, root)
%MISSINGSHOTS The screenshots of the manual that a folder of images lacks, and why.
%   T = gbman.missingShots(folder, root) is a table with the string columns shot and reason,
%   a row for each screenshot of gbman.shotList(root) without folder/<shot>.png: the error in
%   a record of gbman.shots in the folder (shots_<p>of<n>.csv, the latest that has one), or
%   'not taken'. root is the folder manual of the app when not given.

if nargin < 2
    root = manualFolder();
end
shot = gbman.shotList(root).shot;
shot = shot(arrayfun(@(s) ~isfile(fullfile(folder, s + ".png")), shot));
reason = repmat("not taken", numel(shot), 1);
files = dir(fullfile(folder, 'shots_*of*.csv'));
[~, order] = sort([files.datenum]);
for f = reshape(files(order), 1, [])
    lines = split(string(fileread(fullfile(f.folder, f.name), 'Encoding', 'UTF-8')), newline);
    for line = reshape(lines(2:end), 1, [])
        words = strtrim(split(line, ";"));
        if numel(words) == 3 && strlength(words(3)) > 0
            reason(shot == words(1)) = words(3);
        end
    end
end
T = table(shot, reason);
end
