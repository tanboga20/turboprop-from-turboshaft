function exe = edgePath()
%EDGEPATH Where Microsoft Edge (msedge.exe) is on this computer; '' when it is not.
%   exe = gbd.report.edgePath() looks, in this order, at
%     - the default value of the registry key
%       SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\msedge.exe under
%       HKEY_LOCAL_MACHINE, then under HKEY_CURRENT_USER (where Windows itself looks up
%       a program by its name);
%     - Microsoft\Edge\Application\msedge.exe under %ProgramFiles(x86)%, then under
%       %ProgramFiles%;
%   and returns the first that names a file. Edge is the one outside program the app
%   uses: gbd.report.printPdf prints its PDFs with it.

key = 'SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\msedge.exe';
for root = {'HKEY_LOCAL_MACHINE', 'HKEY_CURRENT_USER'}
    try
        exe = strtrim(strrep(winqueryreg(root{1}, key), '"', ''));
    catch                                   % no such key, or not Windows
        exe = '';
    end
    if ~isempty(exe) && isfile(exe)
        return
    end
end
for name = {'ProgramFiles(x86)', 'ProgramFiles'}
    base = getenv(name{1});
    if ~isempty(base)
        exe = fullfile(base, 'Microsoft', 'Edge', 'Application', 'msedge.exe');
        if isfile(exe)
            return
        end
    end
end
exe = '';
end
