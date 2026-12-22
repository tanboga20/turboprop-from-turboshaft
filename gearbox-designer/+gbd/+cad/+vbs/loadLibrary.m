function txt = loadLibrary(title)
%LOADLIBRARY The first lines of every CATIA script: the locale, its title and catlib.vbs.
%   txt = gbd.cad.vbs.loadLibrary(title): title one line about the script. The library is
%   loaded from the folder the script lies in. SetLocale comes first, so that numbers have a
%   decimal point whatever the language of Windows is.

txt = strjoin({'SetLocale 1033'
    [''' ' regexprep(title, '[^ -~]', '?') '. Run it with the 32-bit script host while CATIA V5 is open.']
    'Dim files'
    'Set files = CreateObject("Scripting.FileSystemObject")'
    'ExecuteGlobal files.OpenTextFile(files.GetParentFolderName(WScript.ScriptFullName) & "\catlib.vbs").ReadAll'
    ''}, newline);
end
