function p = cscriptPath()
%CSCRIPTPATH The 32-bit script host of Windows, which runs the CATIA scripts.
%   p = gbd.cad.cscriptPath() is C:\Windows\SysWOW64\cscript.exe (of the folder Windows is
%   in), '' where there is none. The scripts take the 32-bit host because CATIA V5 R19 is
%   a 32-bit program, as in the earlier T700 study (catlib.vbs).

p = '';
if ~ispc
    return
end
windows = getenv('SystemRoot');
if isempty(windows)
    windows = 'C:\Windows';
end
file = fullfile(windows, 'SysWOW64', 'cscript.exe');
if isfile(file)
    p = file;
end
end
