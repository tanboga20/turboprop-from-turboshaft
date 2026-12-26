function [out, pairs, T_in] = heat(res, what)
%HEAT The temperature page of a design, with the oil it holds and a cruise point for each engine.
%   p = heat(res, 'play') is gbd.calc.thermal.plays with the inputs of the design
%   (gbd.calc.thermal.designSets) and its defaults for the rest. The cruise of the page is here
%   the step of the mission with the least torque, so that the temperature of every step lies
%   between two calculated points.
%   p = heat(res, 'hot') has only the highest temperature of each bearing.
%   [q, pairs, T_in] = heat(res, 'teeth') is only the pair of teeth nearest to scuffing and all pairs
%   (gbd.calc.thermal.worstTeeth), with the oil at the inlet [°C].

sets = gbd.calc.thermal.designSets(res);
in = gbd.calc.shared.standard('thermal');
for f = reshape(fieldnames(sets(1).values), 1, [])
    in.(f{1}) = sets(1).values.(f{1});
end
mission = res.R.in.mission;
least = in.top_pct * min(mission(mission(:, 1) > 0, 2));
if least < min(100, in.top_pct)
    in.cruise_pct = least;
end
T_in = in.Tin_C;
pairs = [];
if strcmp(what, 'teeth')
    [out, pairs] = gbd.calc.thermal.worstTeeth(in);
else
    out = gbd.calc.thermal.plays(in, what);
end
end
