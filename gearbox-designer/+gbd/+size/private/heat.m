function out = heat(res, teethOnly)
%HEAT The temperature page of a design, with the oil it holds and a cruise point for each engine.
%   out = heat(res) is gbd.calc.thermal.compute with the inputs of the design
%   (gbd.calc.thermal.designSets) and its defaults for the rest. The cruise of the page is here
%   the step of the mission with the least torque, so that the temperature of every step lies
%   between two calculated points.
%   q = heat(res, true) is only the pair of teeth nearest to scuffing (gbd.calc.thermal.worstTeeth).

sets = gbd.calc.thermal.designSets(res);
in = gbd.calc.defaults(gbd.calc.thermal.spec());
for f = reshape(fieldnames(sets(1).values), 1, [])
    in.(f{1}) = sets(1).values.(f{1});
end
mission = res.R.in.mission;
least = in.top_pct * min(mission(mission(:, 1) > 0, 2));
if least < min(100, in.top_pct)
    in.cruise_pct = least;
end
if nargin > 1 && teethOnly
    out = gbd.calc.thermal.worstTeeth(in);
    return
end
out = gbd.calc.thermal.compute(in);
end
