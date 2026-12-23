function [sel, L, own, sized] = apply(arch, S, in, sel, L, build)
%APPLY The selected design of an architecture run with its shafts sized for every condition.
%   [sel, L, own, sized] = gbd.size.apply(arch, S, in, sel, L, build): sel is the selection of the
%   run and L the design its trace describes (gbd.arch.select.apply); the other inputs and sized
%   are those of gbd.size.shafts. Where a shaft changes, L, sel.best and the entry of sel.best_N
%   become the sized design, and own is in with the diameters (own.sized) and with whether the trace
%   gets the step layout.sizes (own.size_step), which the trace entries of the run read. The step of the selection (select) keeps the selection of the search, because
%   it compares the designs before their shafts are sized. sized has two more fields, mass_from
%   and mass_to, the calculated mass [kg] of the design before and after. A run without a selected
%   design stays as it is, and one with S.own_sizes = false (gbd.run, 'OwnSizes').

own = in;
sized = struct('shafts', struct(), 'records', gbd.size.record(), 'rounds', 0, 'table', [], ...
    'torsion', [], 'mass_from', L.mass.total, 'mass_to', L.mass.total);
if isempty(sel.best) || (isfield(S, 'own_sizes') && ~S.own_sizes)
    return
end
before = L;
[L, sized] = gbd.size.shafts(arch, S, in, L, build);
[sized.mass_from, sized.mass_to] = deal(before.mass.total, L.mass.total);
own.size_step = ~isempty(sized.records);          % the trace has the step layout.sizes
if isempty(fieldnames(sized.shafts))
    return
end
own.sized = sized.shafts;
for k = find(~cellfun(@isempty, sel.best_N))
    if isequaln(sel.best_N{k}, before)
        sel.best_N{k} = L;
    end
end
sel.best = L;
end
