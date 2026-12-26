function c = limitCheck(id, label, value, limit, unit, sense, why, zeroLoad)
%LIMITCHECK A check of a value against its limit.
%   c = gbd.calc.shared.limitCheck(id, label, value, limit, unit, sense, why)
%   c = gbd.calc.shared.limitCheck(id, label, value, limit, unit, sense, why, zeroLoad)
%   is a gbd.calc.check of id and label ({tr, en}) in unit:
%     sense 'min'   passes when value >= limit
%     sense 'max'   passes when value <= limit
%   otherwise it is a finding. Its reason gives the value and the limit in a sentence of
%   each language (gbd.calc.shared.limitReason). When the value
%   or the limit is empty or NaN the check is not evaluated, its reason why ({tr, en}),
%   and an empty one is NaN in the check. When the value or the limit is infinite (a
%   safety or a life without load) there is no bound to judge: the check is not
%   evaluated, never passed or failed, its value kept (the page shows it as ∞ with its
%   cause, gbd.ui.valueText) and its reason gbd.ui.notEvaluated. An infinite value is
%   read with the cause gbd.ui.causeOf(zeroLoad): 'zero_load' when zeroLoad is true (the
%   calculator's out.zero_load, the one flag its checks and its page read), 'unbounded'
%   otherwise (zeroLoad false, the default). An infinite limit is always unbounded.
%   Error gbd:calc:sense for a sense other than 'min' or 'max' (a programming error).

if ~any(strcmp(sense, {'min', 'max'}))
    error('gbd:calc:sense', 'Check %s: the sense must be ''min'' or ''max''.', id);
end
if nargin < 8
    zeroLoad = false;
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
unbounded = gbd.ui.notEvaluated(value, gbd.ui.causeOf(zeroLoad));
if isempty(unbounded)
    unbounded = gbd.ui.notEvaluated(limit, 'unbounded');
end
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
    gbd.calc.shared.limitReason(value, limit, unit, sense));
end
