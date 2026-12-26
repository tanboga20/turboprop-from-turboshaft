function [sel, L, own, sized] = apply(arch, S, in, sel, L, build)
%APPLY The selected design of an architecture run with its shafts sized for every condition.
%   [sel, L, own, sized] = gbd.size.apply(arch, S, in, sel, L, build): sel is the selection of the
%   run and L the design its trace describes (gbd.arch.select.apply); the other inputs and sized
%   are those of gbd.size.shafts. Where a shaft changes, L, sel.best and the entry of sel.best_N
%   become the sized design, and own is in with the diameters (own.sized) and with whether the trace
%   gets the step layout.sizes (own.size_step), which the trace entries of the run read. The step
%   of the selection (select) keeps the shafts of the search; the drawn masses it compares are
%   those with the final shafts. A search that weighed its designs has sized the selected one
%   already (sel.weighed.made, gbd.arch.select.weigh): that design is taken, and the field leaves
%   sel. sized has three more fields, estimates [kg] of the design: mass_from with the shafts its strength
%   asks for, mass_listed as the search compared it (in M1, M2 and M4 with the final propeller shaft)
%   and mass_to with every shaft sized. A run without a selected design stays as it is, and one with
%   S.own_sizes = false (gbd.run, 'OwnSizes').

own = in;
sized = struct('shafts', struct(), 'records', gbd.size.record(), 'rounds', 0, 'table', [], ...
    'torsion', [], 'span', [], 'sump', 0, 'mass_from', L.mass.total, 'mass_listed', L.mass.total, ...
    'mass_to', L.mass.total, 'holds', true);
made = [];
if isfield(sel.weighed, 'made')
    made = sel.weighed.made;
    sel.weighed = rmfield(sel.weighed, 'made');
end
if isempty(sel.best) || (isfield(S, 'own_sizes') && ~S.own_sizes)
    return
end
[before, as] = deal(L);
if isempty(made)
    [L, sized] = gbd.size.shafts(arch, S, in, L, build);
else
    [L, sized] = deal(made.L, made.sized);
    before.mass = made.first.mass;                 % without the final propeller shaft of the search
end
sized.span = [];
if isfield(S, 'least_bore') && isfield(S.least_bore, 'span') && isnan(S.span_prop_mm)  % a given one stays
    sized.span = S.least_bore.span;
end
sized.sump = gbd.arch.layout.sumpGrowth(in);      % how much wider the housing is for its oil
[sized.mass_from, sized.mass_listed, sized.mass_to] = deal(before.mass.total, as.mass.total, L.mass.total);
own.size_step = ~isempty(sized.records);          % the trace has the step layout.sizes
if isempty(fieldnames(sized.shafts))
    return
end
own.sized = sized.shafts;
for k = find(~cellfun(@isempty, sel.best_N))
    if isequaln(sel.best_N{k}, as)
        sel.best_N{k} = L;
    end
end
sel.best = L;
end
