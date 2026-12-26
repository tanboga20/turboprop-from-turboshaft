function x = result(tool, set, load, c, unsure)
%RESULT The checks of one calculation, as gbd.audit.evaluate reads them.
%   x = gbd.audit.result()                      none, a 1x0 struct array with the fields
%   x = gbd.audit.result(tool, set, load, c)    one element per check of the gbd.calc.check
%                                               list c, with the fields
%     tool     id of the tool (gbd.tools.catalog)
%     id       id of the check
%     set      number of the input set of that tool it belongs to
%     load     load of that set, 'rated' or 'limit'; '' where all have the same
%     part_tr, part_en     what was calculated, the label of the set
%     label_tr, label_en   what was checked
%     state    'pass', 'finding' or 'not_evaluated', or 'nothing': there is nothing to judge, as
%              no load reaches the part, so that its safety factor or life has no bound, or as
%              the design has no such part. The full check adds 'value', a value without a
%              limit, and 'estimate', one taken over from another design
%              (gbd.audit.housingRows)
%     value, limit, unit, reason_tr, reason_en   of the check
%     page     id of the tool that shows it
%     detail_tr, detail_en   more for the opened row of the full check, as HTML; '' for most
%   set is a struct with the fields k, label_tr, label_en.
%   x = gbd.audit.result(..., unsure) with the ids of the checks that only the worst estimate
%   fails while the best one passes (the field unsure of a result): the audit shows their
%   value without a verdict, as the result is not certain.

x = struct('tool', {}, 'id', {}, 'set', {}, 'load', {}, 'part_tr', {}, 'part_en', {}, 'label_tr', {}, ...
    'label_en', {}, 'state', {}, 'value', {}, 'limit', {}, 'unit', {}, 'reason_tr', {}, 'reason_en', {}, 'page', {}, ...
    'detail_tr', {}, 'detail_en', {});
x = reshape(x, 1, 0);
if nargin == 0
    return
end
if nargin < 5
    unsure = {};
end
for k = 1:numel(c)
    state = c(k).state;
    if ~any(strcmp(state, {'pass', 'finding', 'not_evaluated'}))
        error('gbd:audit:state', 'Unknown state ''%s'' of the check %s:%s.', char(state), tool, c(k).id);
    end
    value = number(c(k).value);
    if strcmp(state, 'not_evaluated') ...
            && isequal({c(k).reason_tr, c(k).reason_en}, gbd.ui.notEvaluated(Inf, 'zero_load'))
        state = 'nothing';
    elseif strcmp(state, 'finding') && any(strcmp(unsure, c(k).id))
        state = 'not_evaluated';
    end
    x(k) = struct('tool', tool, 'id', c(k).id, 'set', set.k, 'load', load, 'part_tr', set.label_tr, ...
        'part_en', set.label_en, 'label_tr', c(k).label_tr, 'label_en', c(k).label_en, 'state', state, ...
        'value', value, 'limit', number(c(k).limit), 'unit', c(k).unit, 'reason_tr', c(k).reason_tr, ...
        'reason_en', c(k).reason_en, 'page', tool, 'detail_tr', '', 'detail_en', '');
end
end

function v = number(v)
% A value as one number; NaN for none and for a list.
if ~(isnumeric(v) && isscalar(v))
    v = NaN;
end
v = double(v);
end
