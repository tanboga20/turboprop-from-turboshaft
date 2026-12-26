function P = oneSpurGearPlan()
%ONESPURGEARPLAN The part plan of one spur gear, made by the part builders.
%   P = oneSpurGearPlan(): a sun of 39 teeth of module 2.25 mm, 40 mm wide, with a bore of
%   50 mm (sizes chosen for the tests), numbered RGB-01-001. It has the fields of a part
%   plan the comparison reads; no design stands behind it.
%   tests/fixtures/cad/plan_one_spur_gear.json is this plan as jsonencode writes it. After
%   a change of the builders write it again:
%     gbd.io.writeAtomic(file, jsonencode(oneSpurGearPlan(), 'PrettyPrint', true))
%
%   Shared helper of the tests (not a test itself).

G = struct('z', 39, 'mn', 2.25, 'alpha_n', 20, 'b', 40);
P = struct('version', 1, 'arch', 'M1', 'project', 'RGB', 'units', 'mm', ...
    'parts', gbd.cad.part.gear('sun', G, struct('bore', 50)));
P = gbd.cad.numbering(P, [], 'RGB');
end
