function D = asListed(code, S, in, D, built)
%ASLISTED A chosen design with the estimate the search listed it with.
%   D = gbd.arch.select.asListed(code, S, in, D, built): code is the architecture, S the inputs of the
%   run, in its sizing inputs, D the chosen design ([] without one) and built(in, L) builds its teeth again. The
%   search over every width (gbd.goal.everyWidth) gives each design of M1, M2 and M4 the propeller
%   shaft that all of them need (gbd.size.propSections), and compares the masses with it. A design that
%   is chosen from it gets this shaft here too, so that the step of the choice shows one
%   estimate for one design. The shafts are sized from the same start in both. Every other D stays.

[~, free] = gbd.arch.stage.widths(S);
if ~free || ~isfield(in, 'stage') || numel(D) ~= 1 || ~any(strcmp(code, {'M1', 'M2', 'M4'}))
    return
end
if isfield(S, 'least_bore')                 % what the settled design asked for is left to the sizing
    S.least_bore = rmfield(S.least_bore, intersect({'inp', 'mid', 'inter', 'prop'}, fieldnames(S.least_bore)));
end
d = gbd.size.propSections(code, S, in, D(1), @(x) D(1));
k = gbd.size.withProp(D(1), in, d);
if isempty(d) || k == 0
    return
end
in.sized.prop = d(k, :);
L = built(in, D(1));
if ~isempty(L)
    D = L;
end
end
