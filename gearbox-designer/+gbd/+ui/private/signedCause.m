function cause = signedCause(x, cause)
%SIGNEDCAUSE The cause an infinite value is read with, from its sign: 'zero_load' or 'unbounded'.
%   cause = signedCause(x, cause) is 'zero_load' when the given cause is 'zero_load'
%   (gbd.ui.causeOf) and every infinite element of x is +Inf (a safety or a life without
%   load); otherwise 'unbounded', the general reason (a -Inf, or an Inf no zero load
%   explains). Shared by gbd.ui.valueText and gbd.ui.notEvaluated.
%   Error gbd:ui:cause for a cause other than 'zero_load' or 'unbounded'.

if ~any(strcmp(cause, {'zero_load', 'unbounded'}))
    error('gbd:ui:cause', 'The cause of an infinite value must be ''zero_load'' or ''unbounded''.');
end
if ~(strcmp(cause, 'zero_load') && all(x(isinf(x)) > 0))
    cause = 'unbounded';
end
end
