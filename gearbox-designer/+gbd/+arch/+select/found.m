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
%   With o.keep, the result of an earlier search, R is that of one of its designs with other inputs. It
%   gets the designs, the groups, the counts and the weighing of that search, all as the search left them.
%   Only its own group has it as the lightest design (best_N). R.found is the design as the search had it.

if ~isempty(o.keep)
    for f = {'groups', 'n_sets', 'n_designs', 'n_pruned', 'designs', 'best_N', 'weighed'}
        R.(f{1}) = o.keep.(f{1});
    end
    if isfield(o.keep.best, 'stage')        % found by the search over every width, so named by its stages
        R.best.stage = o.choice.stage;
    end
    R.best_N{group} = R.best;
    if isfield(R.weighed, 'proof') && ~isempty(R.weighed.proof)
        R.weighed.proof.grown = true;       % its comparison is of the designs before their shafts grew
    end
    if isfield(o.keep, 'found')
        R.found = o.keep.found;
    else
        R.found = o.keep.best;
    end
elseif ~isempty(o.choice)
    [R.groups, R.n_sets, R.n_designs, R.n_pruned, R.best_N] = deal(R.groups(group), R.n_sets(group), ...
        R.n_designs(group), R.n_pruned(group), R.best_N(group));
elseif ~isempty(o.wide)
    R.n_pruned = o.wide.n_pruned - R.weighed.added;
end
end
