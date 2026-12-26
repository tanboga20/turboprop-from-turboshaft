function ec = contamination(step, large)
%CONTAMINATION The contamination factor e_C of a rolling bearing by its cleanliness.
%   ec = gbd.std.iso281.contamination(step, large) is the factor for the cleanliness step 0
%   (extreme cleanliness), 1 (high), 2 (normal), 3 (slight contamination), 4 (typical),
%   5 (severe) and 6 (very severe). large says whether the pitch diameter is 100 mm or more.
%
%   The rule is the app's own, fitted to the lower (safe) values of ISO 281:2007, Table 13:
%   from step 1 on e_C falls by the same amount from step to step, and it never falls below 0:
%       100 mm and more   e_C = 1 - 0.2 step
%       below 100 mm      e_C = 0.81 - 0.17 step, to one decimal
%   Step 0 is 1 for every size. Compared with the table on 2026-12-23 the rule gives the same
%   value for every step and both sizes. The equations of ISO 281:2007, Annex A are not used:
%   they need the measured particle count of the oil and the film of the bearing, which a
%   preliminary design does not have.

if large
    ec = 1 - 0.2 * step;
else
    ec = round(0.81 - 0.17 * step, 1);
end
ec(step == 0) = 1;
ec = round(max(ec, 0), 10);
end
