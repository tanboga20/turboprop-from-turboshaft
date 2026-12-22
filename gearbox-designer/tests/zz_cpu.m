function zz_cpu(port)
% a CPU profile of the browser for 8 seconds, beside MATLAB (zz_cdp.js), into zz_out.txt; first call: the port
persistent p
here = fileparts(mfilename('fullpath'));
if nargin, p = port; zz_log('debugging port %d', p); return, end
if isempty(p) || p == 0, return, end
system(sprintf('start "" /b node "%s" %d 8 "%s" >nul 2>&1', fullfile(here, 'zz_cdp.js'), p, fullfile(fileparts(here), 'zz_out.txt')));
end
