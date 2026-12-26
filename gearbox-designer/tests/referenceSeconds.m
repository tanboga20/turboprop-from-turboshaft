function s = referenceSeconds()
%REFERENCESECONDS The time of one fixed calculation on this machine [s].
%   s = referenceSeconds() runs a calculation that never changes and calls nothing of the
%   app: numbers in a loop, structs, texts and small systems of equations, the kinds of
%   work a check of a design is made of. A test that holds a time compares it with s, so
%   the same limit holds on a fast machine and on a slow one.
%   The shortest of five runs counts: another program can only make a run longer.
%
%   Shared helper of the tests (not a test itself).

s = Inf;
for run = 1:5
    t = tic;
    work();
    s = min(s, toc(t));
end
end

function total = work()
total = 0;
rows = struct('id', {}, 'value', {}, 'text', {});
for k = 1:4000
    x = 0;
    for j = 1:200
        x = x + sin(k * j) / (1 + j ^ 2);
    end
    A = toeplitz([4 1 0 0 0 0]) + diag(1:6) * k / 4000;
    y = A \ ones(6, 1);
    rows(mod(k, 50) + 1) = struct('id', sprintf('row_%d', k), 'value', x + sum(y), 'text', '');
    t = regexprep(sprintf('%.4f mm (%s)', x, rows(mod(k, 50) + 1).id), '(\d)\.(\d)', '$1,$2');
    total = total + numel(strsplit(t, ' ')) + nnz(strcmp({rows.id}, 'row_7'));
end
end
