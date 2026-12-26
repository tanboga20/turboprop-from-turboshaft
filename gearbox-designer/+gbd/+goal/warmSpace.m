function S = warmSpace(S, low)
%WARMSPACE The inputs of a goal search whose planet bearings are judged warm from the start.
%   S = gbd.goal.warmSpace(S, low): low is the lightest design as a run result, S the inputs of the run.
%   Where a planet bearing of low does not last while it runs, S.least_bore.planets carries its temperatures
%   (gbd.size.warmPlanets) to the designs of the same arrangement (gbd.size.hotPlanets). The search then
%   leaves out teeth whose bearing is too small for them before it builds a design. Without this it
%   calculates such designs one by one, about 8 s each, and may end its time without an answer.
%   The temperatures of another design differ a little. The search takes them COOLER K lower, an assumption:
%   so it leaves out only what would not last then either. The designs it finds are judged at their own
%   temperatures (gbd.goal.quickCheck). S comes back as it is where the planet bearings of low last.

COOLER = 5;
p = gbd.size.warmPlanets(gbd.size.withRunning(low));
if ~isempty(p)
    p.T_C = p.T_C - COOLER;
    S.least_bore = struct('arch', low.arch, 'planets', p);
end
end
