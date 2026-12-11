function c = limitCheck(id, label, value, limit, unit, sense, why, zeroLoad)
%LIMITCHECK A check of a value against its limit.
%   c = gbd.calc.shared.limitCheck(id, label, value, limit, unit, sense, why)
%   c = gbd.calc.shared.limitCheck(id, label, value, limit, unit, sense, why, zeroLoad)
%   is a gbd.calc.check of id and label ({tr, en}) in unit:
%     sense 'min'   passes when value >= limit
%     sense 'max'   passes when value <= limit
%   otherwise it is a finding. Its reason says the rule with the value and the limit in
%   the number format of each language (calc_reason_min, calc_reason_max). When the value
%   or the limit is empty or NaN the check is not evaluated, its reason why ({tr, en}),
%   and an empty one is NaN in the check. When the value or the limit is infinite (a
%   safety or a life without load) there is no bound to judge: the check is not
%   evaluated, never passed or failed, its value kept (the page shows it as ∞ with its
%   cause, gbd.ui.valueText) and its reason gbd.ui.notEvaluated: the cause 'zero_load'
%   when zeroLoad is true (the load of the value is zero: the calculator's out.zero_load),
%   'unbounded' otherwise (zeroLoad false, the default).
%   Error gbd:calc:sense for a sense other than 'min' or 'max' (a programming error).

if ~any(strcmp(sense, {'min', 'max'}))
    error('gbd:calc:sense', 'Check %s: the sense must be ''min'' or ''max''.', id);
end
cause = 'unbounded';
if nargin > 7 && zeroLoad
    cause = 'zero_load';
end
if isempty(value)
    value = NaN;
end
if isempty(limit)
    limit = NaN;
end
if isnan(value) || isnan(limit)
    c = gbd.calc.check(id, label, 'not_evaluated', value, limit, unit, why);
    return
end
unbounded = gbd.ui.notEvaluated([value limit], cause);
if ~isempty(unbounded)
    c = gbd.calc.check(id, label, 'not_evaluated', value, limit, unit, unbounded);
    return
end
if strcmp(sense, 'min')
    ok = value >= limit;
else
    ok = value <= limit;
end
state = 'finding';
if ok
    state = 'pass';
end
c = gbd.calc.check(id, label, state, value, limit, unit, ...
    gbd.calc.shared.say(['calc_reason_' sense], value, limit));
end
