function r = inPlaceOf(r, res)
%INPLACEOF The run r of one design as the result of the run res, whose design it replaces.
%   r = inPlaceOf(r, res): r with the sources and the revision of the inputs of res and with what res
%   found for the other arrangements, ranked again, and the designs it found nearly as light.

for f = intersect({'sources', 'revision', 'stale'}, fieldnames(res))'
    r.(f{1}) = res.(f{1});
end
if isfield(res, 'near')
    r.near = gbd.goal.near(res.near, r);    % its own run searched nothing
end
if isempty(res.candidates)
    return
end
k = ~strcmp({r.candidates.code}, r.arch);
r.candidates(k) = res.candidates(k);
if nnz(~isnan([r.candidates.rank])) > 1
    order = gbd.arch.rank(r.candidates, r.params);
    for j = 1:numel(order)
        r.candidates(order(j)).rank = j;
    end
end
end
