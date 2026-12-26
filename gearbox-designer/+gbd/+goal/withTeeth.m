function X = withTeeth(X, want)
%WITHTEETH The space of an arrangement with one tooth set.
%   X = gbd.goal.withTeeth(X, want): X is a space (gbd.arch.m0.space), want a cell with the tooth counts of
%   each stage under the names they have there. The new X has that tooth set alone. Without it there is the
%   error gbd:sens:teeth, which a run makes a message of.
%   gbd.goal.search does this with S.only_teeth, which gbd.sens.sameTeeth adds to the inputs.

row = true(size(X.P, 1), 1);
for j = 1:numel(want)
    st = X.stages{j};
    ok = true(size(X.P, 1), 1);
    for f = reshape(fieldnames(want{j}), 1, [])
        z = st.(f{1});
        ok = ok & z(X.P(:, j)) == want{j}.(f{1});
    end
    row = row & ok;
end
k = find(row, 1);
if isempty(k)
    error('gbd:sens:teeth', 'The tooth counts do not suit these inputs.');
end
K = size(X.P, 1);
for j = 1:numel(X.stages)
    X.stages{j} = oneRow(X.stages{j}, X.P(k, j));
end
teeth = X.teeth(k);
X.teeth = @(~) teeth;
for f = {'N', 'u', 'ratio', 'hunt', 'phase'}
    if isfield(X, f{1})
        assert(size(X.(f{1}), 1) == K);
        X.(f{1}) = X.(f{1})(k, :);
    end
end
X.P = ones(1, size(X.P, 2));
end

function st = oneRow(st, i)
% The stage st with its option i alone: every field with a row for each option gets that row.
n = numel(optionOf(st));
for f = reshape(fieldnames(st), 1, [])
    x = st.(f{1});
    if isstruct(x)
        for m = 1:numel(x)
            for g = reshape(fieldnames(x), 1, [])
                if isnumeric(x(m).(g{1})) && size(x(m).(g{1}), 1) == n
                    x(m).(g{1}) = x(m).(g{1})(i, :);
                end
            end
        end
        st.(f{1}) = x;
    elseif isnumeric(x) && size(x, 1) == n
        st.(f{1}) = x(i, :);
    end
end
end

function z = optionOf(st)
if isfield(st, 'zs')
    z = st.zs;
else
    z = st.z1;
end
end
