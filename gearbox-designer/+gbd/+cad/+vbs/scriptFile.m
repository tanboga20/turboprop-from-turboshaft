function txt = scriptFile(file, about, line, more)
%SCRIPTFILE A CATIA script as a file of the Windows Script Host.
%   txt = gbd.cad.vbs.scriptFile(file, about, line)
%   txt = gbd.cad.vbs.scriptFile(file, about, line, more)
%     file    name of the script, '<name>.wsf'
%     about   what it does, in one line
%     line    a cellstr, its lines of VBScript
%     more    a cellstr, the libraries it needs beside catlib.vbs, in the order they are loaded
%   txt is the text of the file, UTF-8 with CR LF line ends.
%
%   A .wsf file names its libraries (<script src="...">), and the script host loads them from
%   the folder the file lies in. It also states its encoding, so that Turkish names stand in it
%   as they are read. The coordinates and lists of a script stand beside it in a table of the
%   same name (gbd.cad.vbs.table). catlib.vbs starts with SetLocale, so that numbers have a
%   decimal point whatever the language of Windows is.

libraries = {'catlib.vbs'};
if nargin > 3
    libraries = [libraries, reshape(cellstr(more), 1, [])];
end
load = strcat('<script language="VBScript" src="', libraries(:), '"/>');
txt = strjoin([{'<?xml version="1.0" encoding="utf-8"?>'; '<job>'}; load; {'<script language="VBScript">'
    '<![CDATA['
    ''
    [''' ' file ' - ' regexprep(strrep(about, ']]>', ''), '\s+', ' ') '.']
    ''' Open CATIA V5 first. Then run this file with the 32-bit script host:'
    ['''   %SystemRoot%\SysWOW64\cscript.exe //nologo ' file]}; line(:); {''
    ']]>'
    '</script>'
    '</job>'
    ''}], newline);
txt = strrep(txt, newline, sprintf('\r\n'));
end
