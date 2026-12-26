function c = openChecks(c, in)
%OPENCHECKS The checks of a trace entry that need data the design does not have, left open.
%   c = gbd.arch.entries.openChecks(c, in) gives a check of c (gbd.trace.check) whose data is
%   missing (in.origin of gbd.arch.baseInputs) an infinite limit: it then reads as not
%   evaluated wherever a check is shown (gbd.trace.checkStates), never as passed. Its
%   value stays, computed without what is missing. These are
%     n_f,prop   the fatigue of the propeller shaft while the 1P moment is left out
%     DN_...     the speed of the main bearings while the short-time speed limit is not known
%     n_crit,... the critical speeds while the continuous speed limit is not known; that of
%                the propeller shaft also while the propeller's centre of gravity is not
%   The search itself applies every limit to what is known: a design that fails without
%   the missing load fails with it too. Inputs without origin (a test that gives them itself) have
%   everything, and c comes back as it was.

if ~isfield(in, 'origin')
    return
end
o = in.origin;
for k = 1:numel(c)
    q = c(k).quantity;
    if strcmp(q, 'n_f,prop') && strcmp(o.M_1P, 'left_out')
        c(k) = gbd.trace.check(q, c(k).value, '>=', -Inf);
    elseif startsWith(q, 'DN_') && strcmp(o.overspeed, 'none')
        c(k) = gbd.trace.check(q, c(k).value, '<=', Inf);
    elseif startsWith(q, 'n_crit,') && (strcmp(o.n_cont_max, 'none') ...
            || strcmp(q, 'n_crit,prop') && strcmp(o.prop_cg, 'none'))
        c(k) = gbd.trace.check(q, c(k).value, '>=', -Inf);
    end
end
end
