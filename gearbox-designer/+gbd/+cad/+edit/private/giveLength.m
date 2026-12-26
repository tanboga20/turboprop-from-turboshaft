function E = giveLength(E, k, L)
%GIVELENGTH The length L [mm] of the step k given to the step after it, or before the last.
%   E = giveLength(E, k, L): below zero it is taken away. Nothing changes when only the teeth
%   are beside the step or the other step would have no length left.

S = find(ismember({E.items.type}, {'step', 'teeth'}));
j = find(S == k);
beside = [S(j + 1:min(j + 1, end)), S(max(j - 1, 1):j - 1)];
beside = beside(strcmp({E.items(beside).type}, 'step'));
if ~isempty(beside) && E.items(beside(1)).L + L > 0
    E.items(beside(1)).L = E.items(beside(1)).L + L;
end
end
