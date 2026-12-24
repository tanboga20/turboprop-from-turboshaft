function X = calcRuns(C)
%CALCRUNS Every calculation the calculators of this design gave, in the order of the steps.
%   X is the 1xK struct array of the values of the calculator steps (calcStep).

X = reshape(struct('entry', {}, 'label_tr', {}, 'label_en', {}, 'in', {}, 'out', {}), 1, 0);
for f = reshape(fieldnames(C.got), 1, [])
    v = C.got.(f{1});
    if isstruct(v) && isequal(fieldnames(v), fieldnames(X))
        X = [X, reshape(v, 1, [])]; %#ok<AGROW>
    end
end
end
