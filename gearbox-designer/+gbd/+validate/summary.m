function T = summary(V)
%SUMMARY How far the app is from the published values, per example and quantity.
%   T = gbd.validate.summary(V)
%
%   V holds rows of the validation (gbd.validate.run, or data/validation.csv read with its
%   numbers). T is a table with one row per example and quantity, in the order of V:
%     example, quantity
%     scored      true when the quantity has a verdict; a quantity that is compared but not
%                 scored has a row of its own with scored false
%     n           the number of values compared with a published one (the stages of all runs)
%     worst_pct   the largest |deviation| [%]; NaN when no value has one: a published 0, or
%                 a published value that is only an upper bound
%     band_pct    the deviation that passes [%] (gbd.validate.band): 0 for a count, NaN when
%                 not scored
%     passed      how many of the n passed; NaN when not scored
%   A value that is not published is not counted. A run without a design compares nothing:
%   it is counted in a row 'design' (scored, none passed, no deviation and no band), so
%   that its example does not drop out of the summary. A number of planets that
%   was given to the run is not counted: it is no result (a planet row without a verdict).

names = {'example', 'quantity', 'scored', 'n', 'worst_pct', 'band_pct', 'passed'};
T = table('Size', [0 7], 'VariableNames', names, ...
    'VariableTypes', {'string', 'string', 'logical', 'double', 'double', 'double', 'double'});
given = V.quantity == "planets" & isnan(V.pass);
V = V((V.quantity == "design" | ~isnan(V.published)) & ~given, :);
key = V.example + "|" + V.quantity + "|" + string(~isnan(V.pass));
for k = reshape(unique(key, 'stable'), 1, [])
    R = V(key == k, :);
    scored = ~isnan(R.pass(1));
    [limit, passed] = deal(NaN);
    if scored
        limit = gbd.validate.band(R.quantity(1));
        passed = sum(R.pass == 1);
    end
    T(end + 1, :) = {R.example(1), R.quantity(1), scored, height(R), max(abs(R.deviation_pct)), ...
        limit, passed}; %#ok<AGROW>
end
end
