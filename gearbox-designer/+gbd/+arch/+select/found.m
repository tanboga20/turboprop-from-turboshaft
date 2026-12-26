function R = found(R, o, group)
%FOUND The result of an architecture run after a choice or a search over every width.
%   R = gbd.arch.select.found(R, o, group)
%
%   R is the result as the run built it (gbd.arch.catalog), o its options
%   (gbd.arch.select.runOptions) and group the group of each design. Of a chosen design the
%   group of that design alone is kept, with its counts and its selection: the other groups
%   were not searched, so they must not read as groups without a valid design. A search over
%   every width (o.wide) knows how many tooth sets it left out as heavier; those that the weighing
%   looked at after all (R.weighed.added) are not among them. The result of the
%   run's own search is returned as it is.

if ~isempty(o.choice)
    [R.groups, R.n_sets, R.n_designs, R.n_pruned, R.best_N] = deal(R.groups(group), R.n_sets(group), ...
        R.n_designs(group), R.n_pruned(group), R.best_N(group));
elseif ~isempty(o.wide)
    R.n_pruned = o.wide.n_pruned - R.weighed.added;
end
end
