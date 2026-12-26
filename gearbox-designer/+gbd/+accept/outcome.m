function r = outcome(state, reason, value, files)
%OUTCOME What a step of the library run gives back.
%   r = gbd.accept.outcome(state, reason, value, files)
%   r = gbd.accept.outcome(items, reason, value, files)
%
%   state   one of gbd.accept.states, or the entries of the step (gbd.accept.item): the
%           step then takes the first of the states that one of them has. Entries that were
%           skipped count only when there are no others
%   reason  {tr, en}: why the state is not 'ok', for 'ok' a short result. With entries it may
%           be [] or left out: the number of the entries in that state and the first of them
%   value   what later steps read of this one (gbd.accept.steps); [] or left out for none.
%           A step that needs one without a value is not run
%   files   the files it wrote, a cellstr
%   r has the fields state, reason_tr, reason_en, value, items, files.

items = gbd.accept.item();
if isstruct(state)
    items = reshape(state, 1, []);
    [state, own] = summary(items);
    if nargin < 2 || isempty(reason)
        reason = own;
    end
elseif nargin < 2 || isempty(reason)
    reason = {'', ''};
end
if nargin < 3
    value = [];
end
if nargin < 4
    files = {};
end
r = struct('state', state, 'reason_tr', char(reason{1}), 'reason_en', char(reason{2}), ...
    'value', {value}, 'items', {items}, 'files', {reshape(cellstr(files), 1, [])});
end

function [state, reason] = summary(items)
% The state of a step from its entries, with the text that names the first of them.
say = @gbd.calc.shared.say;
state = 'skipped';
reason = say('accept_items_none');
for s = gbd.accept.states()
    k = find(strcmp({items.state}, s{1}));
    if isempty(k)
        continue
    end
    state = s{1};
    if strcmp(state, 'ok')
        reason = say('accept_items_ok', numel(k));
        return
    end
    first = items(k(1));
    reason = say(['accept_items_' state], numel(items), numel(k), {first.label_tr, first.label_en}, ...
        {first.reason_tr, first.reason_en});
    return
end
end
