function s = materialSource(in, part, earlier)
%MATERIALSOURCE The source of a value a material sets, for the inputs of a trace entry.
%   s = gbd.arch.entries.materialSource(in, part, earlier) names the input that chose the material
%   of the part ('ring', 'shaft', 'housing') and the grade: 'parametre: mat_shaft (4340)'. Where in
%   names no material for it (in.mat, gbd.mat.apply), the value is that of the earlier
%   project and s is earlier.

s = earlier;
if isfield(in, 'mat') && isfield(in.mat, part)
    s = ['parametre: mat_' part ' (' in.mat.(part) ')'];
end
end
