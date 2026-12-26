function c = check(id, label, state, value, limit, unit, reason)
%CHECK One check of a calculator (the checks of its compute output).
%   c = gbd.calc.check(id, label, state, value, limit, unit, reason)
%   c = gbd.calc.check()        the empty check list (0x0, with the fields), to start one
%
%   id      name of the check (a MATLAB name), once in a list
%   label   {tr, en}: what is checked, for a reader, no underscore
%   state   'pass', 'finding' or 'not_evaluated'
%   value, limit   the value checked and its limit; either may be NaN (a check that
%                  cannot be evaluated has no value)
%   unit    their unit text
%   reason  {tr, en}: why the check found something or could not be evaluated; a check
%           that is not evaluated always says why in both languages ({'', ''} otherwise
%           allowed)
%
%   c has the fields id, label_tr, label_en, state, value, limit, unit, reason_tr,
%   reason_en, in this order. A check that cannot be evaluated is never shown as passed.
%   Errors: gbd:calc:state (state not one of the three), gbd:calc:reason (not_evaluated
%   without a reason). Both are programming errors of the calculator.

if nargin == 0
    c = struct('id', {}, 'label_tr', {}, 'label_en', {}, 'state', {}, 'value', {}, ...
        'limit', {}, 'unit', {}, 'reason_tr', {}, 'reason_en', {});
    return
end
if ~any(strcmp(state, {'pass', 'finding', 'not_evaluated'}))
    error('gbd:calc:state', 'Check %s: the state must be ''pass'', ''finding'' or ''not_evaluated''.', id);
end
if strcmp(state, 'not_evaluated') && any(cellfun(@(s) isempty(strtrim(s)), reason))
    error('gbd:calc:reason', 'Check %s is not evaluated: it must say why in both languages.', id);
end
c = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'state', state, ...
    'value', {value}, 'limit', {limit}, 'unit', unit, 'reason_tr', reason{1}, 'reason_en', reason{2});
end
