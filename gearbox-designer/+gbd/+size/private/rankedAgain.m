function res = rankedAgain(res)
%RANKEDAGAIN The result res with its candidates ranked anew.
%   res = rankedAgain(res): the settling has given candidates other masses. Each gets its place again, and
%   the step arch.select of the trace, where there is one, says it with these masses (gbd.arch.rank).

[order, e] = gbd.arch.rank(res.candidates, res.params);
for j = 1:numel(order)
    res.candidates(order(j)).rank = j;
end
k = strcmp({res.trace.id}, 'arch.select');
if any(k)
    res.trace(k) = e;
end
end
