function S = keep(S, res)
%KEEP Values of the registry with which the app takes the materials a design has.
%   S = gbd.mat.keep(S, res): every input mat_... of S that says 'auto' names the grade of the design res (a gbd.run
%   result). For a look at that design under other conditions: they do not change what it is made of.

if ~isfield(res, 'materials') || ~isstruct(res.materials)
    return
end
for p = gbd.mat.inputs()
    if isfield(S, p.id) && strcmp(S.(p.id), 'auto') && isfield(res.materials, p.part)
        S.(p.id) = strrep(res.materials.(p.part).grade, '-', '_');
    end
end
end
