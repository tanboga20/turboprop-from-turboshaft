function [open, o] = quickCheck(r, limits, check, lasts)
%QUICKCHECK The quick part of the full check as conditions of a search for a goal.
%   [open, o] = gbd.goal.quickCheck(r, limits)
%   [open, o] = gbd.goal.quickCheck(r, limits, check, lasts)
%
%   r is the lightest design as a run result and limits the user's own limits
%   (gbd.audit.limits). The quick check of r at its running temperatures (gbd.audit.run, tier 'fast')
%   divides the criteria that drop a design in three:
%     - what the teeth alone decide, and whether the teeth and the planet bearings hold at the temperatures of
%       the design (gbd.size.lasts), is asked of every design, whether r meets it or not: other teeth can;
%     - another one that r fails is no reason to refuse a design: the parts it is about are
%       not sized with the gears. It stands in open, but for the bearing life where it is that of the
%       planet bearings;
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
%              those that are not in open. why names the criterion with the smallest margin that
%              it fails: cause (its id), value and limit
%     passes   whether r meets all of them
%     fault    the first of them that r does not meet: cause, value and limit; [] for none
%     kind, quick   what a check counts as work (gbd.goal.work), and the causes it finds soon
%   check and lasts stand in for gbd.audit.run and gbd.size.lasts in the tests.

TEETH = {'root_static', 'flank_static', 'root_endless', 'flank_fracture', 'pitting', 'tooth_shape', 'planet_assembly'};
if nargin < 3
    check = @gbd.audit.run;
end
if nargin < 4
    lasts = @gbd.size.lasts;
end
A = check(r, struct('tier', 'fast', 'limits', limits));
rows = A.rows([A.rows.blocking] & strcmp({A.rows.tier}, 'fast'));
bad = strcmp({rows.state}, 'fail');
[~, ~, fault] = lasts(r, 0, false);
own = bad & ismember({rows.id}, TEETH);     % r fails it, another design need not
if isempty(fault) && any(own)
    f = rows(find(own, 1));
    fault = struct('cause', f.id, 'value', f.value, 'limit', f.limit);
end
bad = bad & ~own;
names = {'id', 'name_tr', 'name_en', 'value', 'limit', 'unit', 'sense', 'part_tr', 'part_en'};
planets = strcmp({rows.id}, 'bearing_life') & strcmp({rows.tool}, 'calc.planetary');  % lasts asks for these
open = rmfield(rows(bad & ~planets), setdiff(fieldnames(rows), names));
rows = rows(~bad & ~strcmp({rows.id}, 'oil_lines'));
o = struct('fast', @fast, 'passes', isempty(fault), 'open', {open}, 'limits', limits);
o.fault = fault;
only = {rows.id};
WARM = {'at its temperatures'};             % the question that lasts answers
SOON = {'overtorque', 'scuffing', 'scuffing_index', 'shaft_deflection'};     % need no plan of the
soon = ismember(only, SOON);                % parts: 0.5 s instead of 5 s
asked = {only(soon), WARM, only(~soon)};
o.kind = 'app';
o.quick = [SOON, {'case_depth', 'planet_life'}];    % the last two are what lasts finds
last = {};                                  % what refused the last design

    function [ok, value, why] = fast(d, value)
        % The next design often fails what the last one failed: that is asked first, alone.
        f = [];
        turns = [{last}, cellfun(@(x) setdiff(x, last, 'stable'), asked, 'UniformOutput', false)];
        for part = turns(~cellfun(@isempty, turns))
            if isequal(part{1}, WARM)
                [ok, ~, why] = lasts(gbd.size.withRunning(d), value, false);
                if ~ok
                    last = WARM;
                    return
                end
                continue
            end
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
