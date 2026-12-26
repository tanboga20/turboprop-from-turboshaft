function [wide, kg, broke] = firstLook(x, tell)
%FIRSTLOOK Every face width of an architecture, and what the lightest design found weighs.
%   [wide, kg, broke] = gbd.arch.firstLook(x, tell): the first part of a run beside others (gbd.arch.eachOne). x is a
%   struct: a, the row of the catalog; S, the inputs of its run, in its sizing inputs; at, its place and the
%   number of architectures; wide, the outputs of gbd.goal.everyWidth in a cell where they are known, else {}.
%   tell(code, k, K) and tell(['width_' code], n, NaN) are the words of gbd.run.
%   wide comes back filled, or {} where the search ended with an error: the run of the architecture then says
%   it, and broke is true. kg is the drawn mass of the lightest design [kg] with its sized shafts, Inf where it
%   does not hold.

[wide, kg, broke] = deal(x.wide, Inf, false);
tell(x.a.code, x.at(1), x.at(2));
try
    if isempty(wide)
        [W, sets] = gbd.goal.everyWidth(x.a, x.S, @(n) tell(['width_' x.a.code], n, NaN), gbd.arch.select.worth(x.S));
        wide = {W, sets};
    end
    W = wide{1};
    if isempty(W)
        return
    end
    [W.designs, W.group, W.best] = deal(W.designs(W.best), W.group(W.best), 1);
    [R, ok] = x.a.run(x.S, gbd.trace.Recorder(), 'Weigh', true, 'Wide', W);
    if ok && R.weighed.holds
        kg = gbd.arch.massOf(R.best);
    end
catch err
    if strcmp(err.identifier, 'gbd:stopped')
        rethrow(err)
    end
    broke = true;
end
end
