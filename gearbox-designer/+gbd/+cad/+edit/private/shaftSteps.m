function S = shaftSteps(E)
%SHAFTSTEPS The steps of a shaft body along its axis.
%   S = shaftSteps(E): k the places of the steps (and of the teeth) in E.items, in their
%   order along z, z0, z1 and R their ends and radii [mm], n their number, ri the radius of
%   the bore, 0 without one.

S.k = find(ismember({E.items.type}, {'step', 'teeth'}));
S.n = numel(S.k);
L = [E.items(S.k).L];
S.z1 = E.z0 + cumsum(L);
S.z0 = S.z1 - L;
S.R = [E.items(S.k).d] / 2;
b = E.items(strcmp({E.items.type}, 'bore'));
S.ri = 0;
if ~isempty(b)
    S.ri = b(1).d / 2;
end
end
