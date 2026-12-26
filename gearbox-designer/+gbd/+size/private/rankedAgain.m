function res = rankedAgain(res, mode)
%RANKEDAGAIN The result res with its candidates ranked anew.
%   res = rankedAgain(res, mode): the settling has given candidates other masses. Each gets its place again,
%   the arrangement shown the first one, with the design of res.R in its row. mode is that of the run the
%   settling began with (res.mode of gbd.run). In an automatic one the step arch.select of the trace says
%   the ranking with these masses (gbd.arch.rank). A design that the settling took by itself was run as a chosen
%   one, whose trace has no such step: it gets it here, as the last one.

res.mode = mode;
if isempty(res.candidates)
    return
end
res.candidates = withShown(res);
[order, e] = gbd.arch.rank(res.candidates, res.params, res.arch);
[res.candidates.rank] = deal(NaN);
for j = 1:numel(order)
    res.candidates(order(j)).rank = j;
end
if strcmp(mode, 'auto')
    k = find(strcmp({res.trace.id}, 'arch.select'), 1);
    if isempty(k)
        k = numel(res.trace) + 1;
    end
    res.trace(k) = e;
end
end
