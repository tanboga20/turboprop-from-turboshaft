function parts = gradeParts(parts, in)
%GRADEPARTS Gives every part of a plan the material that was chosen for it.
%   parts = gbd.cad.plan.gradeParts(parts, in): in the inputs of the run (R.in of a result, with in.mat
%   of gbd.mat.apply). part.grade becomes the grade of the kind of the part (gbd.mat.of): the one
%   material that the mass, CATIA, the parts list, the finite element files, the heat treatment
%   and the cost of the part take from then on. A part that has a grade already keeps it, and a
%   bought part whose material only its maker knows gets none.
%
%   part.material, the class of the material, stays for a steel and for the alloy the class stands for.
%   For any other metal it becomes the grade itself, and mass_kg is that of its density: the
%   parts are drawn before their material is known, and their mass with the class.

for k = 1:numel(parts)
    p = parts(k);
    if ~isempty(p.grade) || isempty(p.material)
        continue
    end
    id = gbd.mat.of(in, p.kind);
    if isempty(id)
        continue
    end
    parts(k).grade = id;
    if strcmp(gbd.mat.grade(id).family, 'steel') || strcmpi(id, p.material)
        continue
    end
    parts(k).material = id;
    parts(k).mass_kg = p.mass_kg * gbd.cad.material(id).rho / gbd.cad.material(p.material).rho;
end
end
