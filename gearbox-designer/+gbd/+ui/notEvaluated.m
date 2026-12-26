function reason = notEvaluated(values, cause)
%NOTEVALUATED Why a check of an infinite value is not evaluated, in both languages.
%   reason = gbd.ui.notEvaluated(values)
%   reason = gbd.ui.notEvaluated(values, cause)
%
%   values are the numbers a check compares (its value and its limit). When one of them
%   is infinite the check has nothing to compare: it is neither passed nor failed but not
%   evaluated, and reason is the 1x2 cellstr {tr, en} that says why and names the cause
%   (value_reason_<cause> of the dictionary). When every one is finite (or NaN, which
%   the check gives its own reason) reason is {}, and the check is judged as usual.
%   cause is 'unbounded' (default) or 'zero_load' (a +Inf safety or life without load);
%   a -Inf always reads as unbounded. Every builder of a check calls it, so the rule is
%   kept in one place (gbd.calc.shared.limitCheck), and gbd.ui.valueText shows such a
%   value as ∞ with the same cause.
%   Error gbd:ui:cause for an unknown cause.

if nargin < 2
    cause = 'unbounded';
end
values = double(values(:));
cause = signedCause(values, cause);
reason = {};
if any(isinf(values))
    key = ['value_reason_' cause];
    reason = {gbd.ui.str(key, 'tr'), gbd.ui.str(key, 'en')};
end
end
