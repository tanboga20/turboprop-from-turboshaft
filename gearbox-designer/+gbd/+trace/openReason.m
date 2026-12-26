function r = openReason(quantity)
%OPENREASON Why a check of a trace entry was left open for want of data, in both languages.
%   r = gbd.trace.openReason(quantity) for a check that holds a value but an infinite limit
%   (gbd.arch.entries.openChecks), by the name of its quantity: the {tr, en} text
%   owndata_open_<name> of the dictionary for the fatigue of the propeller shaft (n_f),
%   the speed of a bearing (DN) and a critical speed (n_crit), which says what is not
%   known and what the value then means; the general reason of an infinite value
%   (gbd.ui.notEvaluated) for any other.

name = regexp(char(quantity), '^(n_f|DN|n_crit)(?=[,_]|$)', 'match', 'once');
if isempty(name)
    r = gbd.ui.notEvaluated(Inf);
else
    r = {gbd.ui.str(['owndata_open_' name], 'tr'), gbd.ui.str(['owndata_open_' name], 'en')};
end
end
