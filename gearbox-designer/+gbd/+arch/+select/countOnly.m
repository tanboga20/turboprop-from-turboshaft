function c = countOnly(c, stage, why)
%COUNTONLY The sets of plain planet bearings that a single limit keeps out, by that limit.
%   c = gbd.arch.select.countOnly(c, stage, why)
%
%   c is the count of the causes of a run (gbd.arch.select.countCause), stage the name of a
%   planetary stage in it ('stage', 'stage1', 'stage2') and why the reason one of its sets
%   passes with no module (gbd.arch.stage.planetarySize). When why has the field only (a
%   set stopped by its plain planet bearing), the set is added to the field only of the
%   cause stage_film, stage_pressure or stage_temperature for each of them that alone
%   stands in its way: a struct with n, the number of such sets, and best, the reading of
%   the one nearest to passing ([] while n is 0). Every one of the three causes gets the
%   field then, so that n = 0 says that lifting this limit alone lets no set pass. Each
%   set is to be given once. gbd.arch.select.causes words it.

if ~isfield(why, 'only')
    return
end
for q = reshape(fieldnames(why.only), 1, [])
    id = [stage '_' q{1}];
    if ~isfield(c, id)
        continue
    end
    if ~isfield(c.(id), 'only')
        c.(id).only = struct('n', 0, 'best', []);
    end
    r = why.only.(q{1});
    if isempty(r)
        continue
    end
    c.(id).only.n = c.(id).only.n + 1;
    if isempty(c.(id).only.best) || r.margin > c.(id).only.best.margin
        c.(id).only.best = r;
    end
end
end
