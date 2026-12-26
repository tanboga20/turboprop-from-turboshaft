function id = idOf(L)
%IDOF What tells a design from the others of its architecture run.
%   id = gbd.arch.select.idOf(L)
%
%   L is a design of an architecture run or of gbd.goal.search. id is a cell with its teeth and, when
%   it comes from a search over every face width (gbd.goal.everyWidth), the modules and width ratios of
%   its stages. A run with one width ratio takes one module for each tooth set.

if isfield(L, 't')
    id = {L.t};
else
    id = {L.t1, L.t2};
end
if isfield(L, 'stage')
    id{end + 1} = L.stage;
end
end
