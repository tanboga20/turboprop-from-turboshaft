function c = limitCheck(id, label, value, limit, unit, sense, why)
%LIMITCHECK A check of a value against its limit.
%   c = gbd.calc.shared.limitCheck(id, label, value, limit, unit, sense, why) is a
%   gbd.calc.check of id and label ({tr, en}) in unit:
%     sense 'min'   passes when value >= limit
%     sense 'max'   passes when value <= limit
%   otherwise it is a finding. Its reason says the rule with the value and the limit in
%   the number format of each language (calc_reason_min, calc_reason_max). When the value
%   or the limit is empty or NaN the check is not evaluated, its reason why ({tr, en}),
%   and an empty one is NaN in the check. A value of +Inf against a lower limit (a safety
%   or a life without load) has no bound to judge: the check is not evaluated, its value
%   NaN and its reason calc_reason_no_load (the rule the gear pair calculator set for a
%   zero torque).
%   Error gbd:calc:sense for a sense other than 'min' or 'max' (a programming error).

if ~any(strcmp(sense, {'min', 'max'}))
    error('gbd:calc:sense', 'Check %s: the sense must be ''min'' or ''max''.', id);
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
if strcmp(sense, 'min') && value == Inf
    c = gbd.calc.check(id, label, 'not_evaluated', NaN, limit, unit, gbd.calc.shared.say('calc_reason_no_load'));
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
