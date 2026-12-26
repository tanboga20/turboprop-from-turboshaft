function detail = detailOf(res)
%DETAILOF What was chosen for a design after its search: walls, ribs, coupling, planet pins, carriers.
%   detail = gbd.calc.shared.detailOf(res) is the field detail of a gbd.run result, [] where it has none.
%   It belongs to the inputs of every kept result of a design (gbd.calc.shared.remember): two designs of the
%   same teeth differ in it.

detail = [];
if isstruct(res) && isscalar(res) && isfield(res, 'detail')
    detail = res.detail;
end
end
