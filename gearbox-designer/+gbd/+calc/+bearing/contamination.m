function e = contamination(class, D_pw)
%CONTAMINATION The contamination factor e_C of a cleanliness class.
%   e = gbd.calc.bearing.contamination(class, D_pw): the lower value of the class (the column
%   class of gbd.calc.bearing.factors().ec) for the pitch diameter D_pw [mm], below 100 mm or
%   from 100 mm (ISO 281:2007, Table 13).

persistent ec
if isempty(ec)
    ec = gbd.calc.bearing.factors().ec;
end
r = ec(ec.class == string(class), :);
e = r.ec_small_lo;
if D_pw >= 100
    e = r.ec_large_lo;
end
end
