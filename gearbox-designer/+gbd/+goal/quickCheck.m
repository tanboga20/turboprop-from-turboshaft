function [open, o] = quickCheck(r, limits, check)
%QUICKCHECK The quick part of the full check as conditions of a search for a goal.
%   [open, o] = gbd.goal.quickCheck(r, limits)
%   [open, o] = gbd.goal.quickCheck(r, limits, check)
%
%   r is the lightest design as a run result and limits the user's own limits
%   (gbd.audit.limits). The quick check of r (gbd.audit.run, tier 'fast') divides the
%   criteria that drop a design in two:
%     - one r fails is no reason to refuse another design: with it nothing would be left, or
%       the parts it is about are not sized with the gears. It stands in open;
%     - every other one holds for the designs of the goal too, but for the speed in the oil
%       lines: it is judged with the bore of the pipe on the lubrication page, the same for every
%       design, and a pipe one size larger cures it (data/audit/cures.csv). The full check of the
%       design shows it.
%   open is a struct array with one element per criterion r fails: id, name_tr and name_en,
%   what holds when it is met; value, limit and unit; sense, 'min' or 'max'; part_tr and
%   part_en, the part it is about.
%   o holds options of gbd.goal.search:
%     open, limits   as above: the result of the search keeps them
%     fast     [ok, value, why] = fast(d, value): the check of the design d (a run result) by
%              those of the second kind. why names the criterion with the smallest margin that
%              it fails: cause (its id), value and limit
%     passes   true: r meets them
%   check stands in for gbd.audit.run in the tests.

if nargin < 3
    check = @gbd.audit.run;
end
A = check(r, struct('tier', 'fast', 'limits', limits));
rows = A.rows([A.rows.blocking] & strcmp({A.rows.tier}, 'fast'));
bad = strcmp({rows.state}, 'fail');
names = {'id', 'name_tr', 'name_en', 'value', 'limit', 'unit', 'sense', 'part_tr', 'part_en'};
open = rmfield(rows(bad), setdiff(fieldnames(rows), names));
rows = rows(~bad & ~strcmp({rows.id}, 'oil_lines'));
o = struct('fast', @fast, 'passes', true, 'open', {open}, 'limits', limits);
only = {rows.id};
soon = ismember(only, {'overtorque', 'scuffing', 'scuffing_index', 'shaft_deflection'});    % need no
asked = {only(soon), only(~soon)};                                  % plan of the parts: 0.5 s instead of 5 s
last = {};                                  % what refused the last design

    function [ok, value, why] = fast(d, value)
        % The next design often fails what the last one failed: that is asked first, alone.
        f = [];
        turns = [{last}, cellfun(@(x) setdiff(x, last, 'stable'), asked, 'UniformOutput', false)];
        for part = turns(~cellfun(@isempty, turns))
            B = check(d, struct('tier', 'fast', 'limits', limits, 'only', part, 'stop', true));
            f = B.rows(strcmp({B.rows.state}, 'fail') & [B.rows.blocking]);
            if ~isempty(f)
                break
            end
        end
        ok = isempty(f);
        why = struct('cause', {}, 'value', {}, 'limit', {});
        if ~ok
            [~, j] = min([f.margin]);
            why = struct('cause', f(j).id, 'value', f(j).value, 'limit', f(j).limit);
            last = {f(j).id};
        end
    end
end
