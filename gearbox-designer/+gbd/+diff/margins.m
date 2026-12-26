function [C, k] = margins(C)
%MARGINS How far each check of a run is from its limit, and the check nearest to it.
%   [C, k] = gbd.diff.margins(C)
%
%   C is a struct array of checks with the fields step (trace entry id), name, value, op
%   and limit (gbd.diff.digest, gbd.diff.counterTrial). C comes back with
%     pass     whether the check holds, by its operator (gbd.trace.check)
%     margin   value/limit for a lower limit ('>=', '>'), limit/value for an upper one
%              ('<=', '<'), as gbd.arch.select.reading measures it: 1 at the limit, below
%              1 when the check fails; NaN for '=='. The quotient says nothing where the
%              limit, or the value under an upper limit, is 0 or below: the margin is then
%              Inf for a check that holds and 0 for one that does not. NaN where the limit is
%              infinite: the data of the check is missing (gbd.arch.entries.openChecks)
%     about    what the check is about: 'design' (the gears, shafts and bearings of the
%              gearbox), 'input' (the propeller tip speed, the flat rating, the screening)
%              or 'search' (the counts and rules of the search, and the closing error of
%              the layout), which say nothing of the strength of the design
%   k is the index of the check that governs the design: of those about the design the one
%   with the smallest margin, the first of equal ones; [] when there is none. A check with
%   an infinite value or limit (gbd.arch.entries.openChecks) has nothing to compare and never
%   governs.

if isempty(C)
    k = [];
    return
end
for j = 1:numel(C)
    c = C(j);
    k = gbd.trace.check(c.name, c.value, c.op, c.limit);
    C(j).pass = k.pass;
    switch c.op
        case {'>=', '>'}
            m = c.value / c.limit;
            signs = c.limit > 0;
        case {'<=', '<'}
            m = c.limit / c.value;
            signs = c.limit > 0 && c.value > 0;
        otherwise
            [m, signs] = deal(NaN, true);
    end
    if ~signs && ~isnan(c.value) && ~isnan(c.limit)
        m = 0;
        if k.pass
            m = Inf;
        end
    end
    if isinf(c.limit)                       % its data is missing: nothing to compare
        m = NaN;
    end
    C(j).margin = m;
    if any(strcmp(c.step, {'teeth.rules', 'select', 'arch.select'})) || strcmp(c.name, 'ΔH')
        C(j).about = 'search';
    elseif startsWith(c.step, {'stage', 'layout.'})
        C(j).about = 'design';
    else
        C(j).about = 'input';
    end
end
k = [];
m = [C.margin];
m(~strcmp({C.about}, 'design') | ~isfinite(m)) = Inf;
[least, at] = min(m);
if isfinite(least)
    k = at;
end
end
