function [mode, from] = gdtMode()
%GDTMODE How the tolerance frames come on a CATDrawing.
%   mode = gbd.cad.drw.gdtMode(): 'native', as objects of CATIA, or 'prims', drawn with lines and
%   texts like the title block. The file data/cad/gdt_mode.csv holds what
%   gbd.cad.drw.gdtProbe has found: one row mode;date;catia;note.
%   [mode, from] = gbd.cad.drw.gdtMode(): from is that row as a struct.
%   Error gbd:drw:gdtMode for another content.

file = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), 'data', 'cad', 'gdt_mode.csv');
T = readtable(file, 'Delimiter', ';', 'TextType', 'char', 'Format', '%s%s%s%s');
if height(T) ~= 1 || ~any(strcmp(T.mode{1}, {'native', 'prims'}))
    error('gbd:drw:gdtMode', '%s has to have one row with the mode ''native'' or ''prims''.', file);
end
from = struct('mode', T.mode{1}, 'date', T.date{1}, 'catia', T.catia{1}, 'note', T.note{1});
mode = from.mode;
end
