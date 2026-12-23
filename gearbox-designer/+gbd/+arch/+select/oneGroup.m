function R = oneGroup(R, g)
%ONEGROUP The result of a run that built a chosen design: the group of that design alone.
%   R = gbd.arch.select.oneGroup(R, g) keeps of the groups of an architecture result R
%   (gbd.arch.catalog) the group g with its counts and its selection. The other groups were
%   not searched, so they must not read as groups without a valid design.

[R.groups, R.n_sets, R.n_designs, R.n_pruned, R.best_N] = deal(R.groups(g), R.n_sets(g), R.n_designs(g), ...
    R.n_pruned(g), R.best_N(g));
end
