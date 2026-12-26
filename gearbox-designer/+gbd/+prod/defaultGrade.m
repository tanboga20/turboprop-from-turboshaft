function id = defaultGrade(part)
%DEFAULTGRADE The material a part is made of until the user picks another.
%   id = gbd.prod.defaultGrade(part): the grade the design gave the part (part.grade,
%   gbd.cad.plan.gradeParts), without one that of the kind of the part (gbd.mat.today). '' for a
%   bought part, whose maker chooses the material, and for the small parts of the oil system,
%   which keep the material of the plan (part.material).

id = '';
if ~strcmp(part.make_buy, 'buy') && ~any(strcmp(part.kind, {'nozzle', 'tube', 'plug', 'block'}))
    if isfield(part, 'grade')
        id = char(part.grade);
    end
    if isempty(id)
        id = gbd.mat.today(part.kind);
    end
end
end
