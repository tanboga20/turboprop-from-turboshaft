function s = emptyGroupText(R, j, lang)
%EMPTYGROUPTEXT Why a group of an architecture result has no selected design, as the views say it.
%   s = gbd.report.emptyGroupText(R, j, lang)
%
%   R is the result of an architecture run (gbd.arch.catalog: n_sets, n_designs,
%   n_pruned and best_N, one element per group of R.groups) and j a group whose
%   selection R.best_N{j} is empty. s is the dictionary row (data/strings.csv) of the
%   first cause that holds, in lang 'tr' or 'en':
%     sum_no_set      no tooth set of the group meets the tooth-count rules
%                     (R.n_sets(j) is 0)
%     sum_no_valid    its tooth sets give no valid design (R.n_designs(j) is 0) and the
%                     search pruned none of them (R.n_pruned(j) is 0)
%     sum_no_within   its valid designs are all outside the limits of the selection
%                     (the mass, the pitch line speed or the axis offset), or the search
%                     pruned candidates of it: in a group with no valid design evaluated,
%                     a candidate is pruned only when the lower bound of its mass is above
%                     the mass limit (gbd.arch.select.prunedSearch), so none of its
%                     designs is within the limits
%   The summary (gbd.report.summaryText) and the table of the app (GearboxDesigner) give
%   this text for such a group.
%   Error gbd:ui:lang for a language other than 'tr' and 'en'.

if R.n_sets(j) == 0
    id = 'sum_no_set';
elseif R.n_designs(j) == 0 && R.n_pruned(j) == 0
    id = 'sum_no_valid';
else
    id = 'sum_no_within';
end
s = gbd.ui.str(id, lang);
end
