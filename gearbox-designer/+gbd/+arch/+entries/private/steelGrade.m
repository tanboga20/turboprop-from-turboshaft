function grade = steelGrade(in)
%STEELGRADE The quality grade of the gear steel of the legacy-form inputs in.
%   grade = steelGrade(in) is the grade of gbd.arch.gearSteels whose limits are those of
%   in.f (sigma_Hlim and sigma_Flim of gear 1), 'MQ' or 'ML'; '' when none has them.

G = gbd.arch.gearSteels();
k = find([G.sHlim] == in.f.sHlim1 & [G.sFlim] == in.f.sFlim1, 1);
grade = '';
if ~isempty(k)
    grade = G(k).grade;
end
end
