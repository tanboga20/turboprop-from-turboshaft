function r = row(k)
%ROW A row of the full check: a criterion and what became of it for one design.
%   r = gbd.audit.row()    none, a 1x0 struct array with the fields
%   r = gbd.audit.row(k)   the row of the criterion k (gbd.audit.criteria), nothing judged yet:
%     id, group, name_tr, name_en, blocking, tier   of the criterion
%     value, limit, unit   of the check that decides it: the failed one with the smallest
%                margin, else the one with the smallest margin. NaN where there is none
%     sense      'min' or 'max', of that check
%     margin     how far the value is inside its limit, as a share of the limit: value/limit - 1
%                for 'min', 1 - value/limit for 'max'. Negative when it fails. NaN beside a limit
%                of zero, where distance says it
%     distance   the same in the unit of the value: value - limit or limit - value
%     much_tr, much_en   margin or distance in words, '' where nothing was judged
%     state      'pass', 'cured' (gbd.audit.cure made it pass), 'fail', 'not_evaluated' or
%                'info': the value is shown and not judged, or the design has nothing it could
%                be judged on
%     cause      why it is not_evaluated or info; '' otherwise:
%                  none      the app cannot evaluate it
%                  later     it needs the detailed check, and only the fast one ran
%                  absent    the app does not have this calculation yet
%                  error     the calculation stopped on an error
%                  data      an input or a toolbox is missing, or the result cannot be trusted
%                  stopped   the check was stopped before its turn
%                  estimate  the value is taken over from another design
%                  part      the design has no part it applies to
%                  company   no limit is given for it
%     part_tr, part_en     the part it is about
%     check_tr, check_en   the check behind it, for a criterion that rests on several
%     reason_tr, reason_en   in a sentence: the value beside its limit, or why there is none
%     tool       id of the page that shows this calculation, '' for none
%     judged, failed   how many parts and load cases were judged, and how many failed
%     detail_tr, detail_en   more on that check for the opened row, as HTML: a picture, what would help.
%                '' for most

names = {'id', 'group', 'name_tr', 'name_en', 'blocking', 'tier', 'value', 'limit', 'unit', 'sense', 'margin', ...
    'distance', 'much_tr', 'much_en', 'state', 'cause', 'part_tr', 'part_en', 'check_tr', 'check_en', 'reason_tr', 'reason_en', 'tool', ...
    'judged', 'failed', 'detail_tr', 'detail_en'};
r = reshape(cell2struct(cell(numel(names), 0), names, 1), 1, 0);
if nargin == 0
    return
end
r = struct('id', k.id, 'group', k.group, 'name_tr', k.name_tr, 'name_en', k.name_en, 'blocking', k.blocking, ...
    'tier', k.tier, 'value', NaN, 'limit', k.limit, 'unit', k.unit, 'sense', k.sense, 'margin', NaN, ...
    'distance', NaN, 'much_tr', '', 'much_en', '', 'state', 'not_evaluated', 'cause', '', 'part_tr', '', 'part_en', '', 'check_tr', '', ...
    'check_en', '', 'reason_tr', '', 'reason_en', '', 'tool', '', 'judged', 0, 'failed', 0, 'detail_tr', '', 'detail_en', '');
end
