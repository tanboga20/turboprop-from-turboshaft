function [C, k] = margins(C)
%MARGINS How far each check of a run is from its limit, and the check nearest to it.
%   [C, k] = gbd.diff.margins(C)
%
%   C is a struct array of checks with the fields step (trace entry id), name, value, op
%   and limit (gbd.diff.digest, gbd.diff.counterTrial). C comes back with
%     margin   value/limit for a lower limit ('>=', '>'), limit/value for an upper one
%              ('<=', '<'), as gbd.arch.select.reading measures it: 1 at the limit, below
%              1 when the check fails; NaN for '=='
%     about    what the check is about: 'design' (the gears, shafts and bearings of the
%              gearbox), 'input' (the propeller tip speed, the flat rating, the screening)
%              or 'search' (the counts and rules of the search, and the closing error of
%              the layout), which say nothing of the strength of the design
%   k is the index of the check that governs the design: of those about the design the one
%   with the smallest margin, the first of equal ones; [] when there is none. A check with
%   an infinite value has nothing to compare and never governs.

k = [];
for j = 1:numel(C)
    c = C(j);
    switch c.op
        case {'>=', '>'}
            C(j).margin = c.value / c.limit;
        case {'<=', '<'}
            C(j).margin = c.limit / c.value;
        otherwise
            C(j).margin = NaN;
    end
    if any(strcmp(c.step, {'teeth.rules', 'select', 'arch.select'})) || strcmp(c.name, 'ΔH')
        C(j).about = 'search';
    elseif startsWith(c.step, {'stage', 'layout.'})
        C(j).about = 'design';
    else
        C(j).about = 'input';
    end
end
if isempty(C)
    return
end
m = [C.margin];
m(~strcmp({C.about}, 'design') | ~isfinite(m)) = Inf;
[least, at] = min(m);
if isfinite(least)
    k = at;
end
end
