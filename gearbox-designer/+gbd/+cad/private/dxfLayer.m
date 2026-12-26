function name = dxfLayer(file)
%DXFLAYER The layer of a part in the section of the assembly: its file name in the letters a
%   DXF layer may have (gbd.cad.dxf.write), at most 31.

name = upper(regexprep(file, '[^A-Za-z0-9$_-]', '_'));
name = name(1:min(31, end));
end
