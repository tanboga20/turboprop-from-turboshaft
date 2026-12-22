function id = defaultGrade(part)
%DEFAULTGRADE The material a part is made of until the user picks another.
%   id = gbd.prod.defaultGrade(part): the grade data/production/default_grades.csv gives the
%   kind of the part (gbd.cad.newPart), the choices of the earlier project; '' for a bought
%   part, whose maker chooses the material.

id = '';
if ~strcmp(part.make_buy, 'buy')
    T = gbd.prod.data('default_grades');
    id = char(T.grade(T.kind == string(part.kind)));
end
end
