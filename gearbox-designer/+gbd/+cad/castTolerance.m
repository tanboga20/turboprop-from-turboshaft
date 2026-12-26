function d = castTolerance(t)
%CASTTOLERANCE How much thinner than its nominal size a cast wall may come out.
%   d = gbd.cad.castTolerance(t) [mm] for the thicknesses t [mm]: half of the total tolerance
%   of the casting. The housing is a casting of the grade rule('cast_dctg') = 11 (ISO
%   8062-3:2023); only the five values this grade needs are here. Small sizes get a finer grade
%   (Table A.2), a wall thickness one grade coarser (clause 9): grade 9 up to 10 mm, 10 up to
%   16 mm, 11 up to 25 mm and 12 above (Table 7). Above 63 mm the value for 63 mm is kept.

if gbd.cad.rule('cast_dctg') ~= 11
    error('gbd:cad:castGrade', 'The tolerances of a cast wall are known for the casting grade 11 only.');
end
UP_TO = [10 16 25 40];
TOTAL = [1.5 2.2 3.2 5 5.6];
d = reshape(TOTAL(1 + sum(reshape(t, 1, []) > UP_TO.', 1)), size(t)) / 2;
end
