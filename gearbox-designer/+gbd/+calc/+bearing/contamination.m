function e = contamination(class, D_pw)
%CONTAMINATION The contamination factor e_C of a cleanliness class.
%   e = gbd.calc.bearing.contamination(class, D_pw): the lower value of the class (the column
%   class of gbd.calc.bearing.factors().ec) for the pitch diameter D_pw [mm], below 100 mm or
%   from 100 mm (ISO 281:2007, Table 13).

persistent name ec                          % the search asks for thousands of bearings
if isempty(ec)
    t = gbd.calc.bearing.factors().ec;
    [name, ec] = deal(t.class, [t.ec_small_lo, t.ec_large_lo]);
end
e = ec(name == string(class), 1 + (D_pw >= 100));
end
