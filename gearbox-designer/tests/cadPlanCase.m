function P = cadPlanCase(bearings)
%CADPLANCASE The part plan of the study design (designCase('M1')) for tests that read one.
%   P = cadPlanCase()          every bearing representative
%   P = cadPlanCase(bearings)  with bearings selected, as the option bearings of
%                              gbd.cad.partPlan takes them
%
%   Shared helper of the tests (not a test itself).

if nargin == 0
    bearings = [];
end
P = gbd.cad.partPlan(designCase('M1'), struct('bearings', bearings));
end
