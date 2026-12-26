function P = cadPlan(s, project)
%CADPLAN The part plan of the blade that the page of the propeller blade has found.
%   P = gbd.blade.cadPlan(s, project) with s of gbd.calc.blade.solve and the name of the project
%   ('' gives 'RGB'): a plan with one part, the blade (gbd.blade.part) at its angle in cruise.
%   gbd.cad.writeJob writes the scripts of it. The blade is no part of the gearbox and stands in
%   no plan of it, so its number has a word of its own, 'RGB-PAL-001'.

k = find(strcmp({s.points.id}, 'cruise'), 1);
project = strtrim(char(project));
if isempty(project)
    project = 'RGB';
end
P = struct('project', project, 'arch', 'blade', 'parts', ...
    gbd.blade.part(s.P.B, s.P.body, s.P.R(k).turn(1)));
P = gbd.cad.numbering(P, '<proje>-PAL-<sira>', project);
end
