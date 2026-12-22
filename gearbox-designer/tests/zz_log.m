function zz_log(varargin)
% one line into zz_out.txt of the app's folder, with the time; also on the screen
s = sprintf(varargin{:});
f = fopen(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'zz_out.txt'), 'a', 'n', 'UTF-8');
fprintf(f, '%s %s\n', char(datetime('now', 'Format', 'HH:mm:ss')), s); fclose(f); fprintf('%s\n', s);
end
