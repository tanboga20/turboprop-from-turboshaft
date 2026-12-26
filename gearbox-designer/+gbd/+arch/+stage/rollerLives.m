function S = rollerLives(S, sets, in)
%ROLLERLIVES The life of the roller planet bearings of many stages, all in one calculation.
%   S = gbd.arch.stage.rollerLives(S, sets, in) for a cell S of stages and the tooth set of each
%   of them gives each stage what gbd.arch.stage.rollerLife gives it alone.

if isempty(S)
    return
end
[b, q, c] = cellfun(@(s, t) gbd.arch.stage.rollerCase(s, t, in), S, num2cell(sets), 'UniformOutput', false);
L = livesOf([b{:}], [q{:}]);
for k = 1:numel(S)
    S{k}.brg.L10r = L(k).L10r_h;
    S{k}.brg.L_nm = L(k).Lnm_h;
    c{k}.b = b{k};
    c{k}.q = q{k};
    S{k}.brg.slice = c{k};
    S{k}.bearing_ok = S{k}.bearing_ok && L(k).Lnm_h >= in.L10_req;
end
end

function L = livesOf(b, q)
% gbd.calc.bearing.sliceLife of each bearing. The last ones calculated are kept: a search repeated with
% other strengths of the teeth meets most of its bearings again. A few alone are calculated: to look
% for them among thousands takes longer.
[KEPT, FEW] = deal(20000, 50);
if numel(b) < FEW
    L = reshape(gbd.calc.bearing.sliceLife(b, q), 1, []);
    return
end
persistent known
X = [table(rmfield(b, 'load_on')), table(q)];
if isempty(known) || size(known.X, 2) ~= size(X, 2)
    known = struct('X', zeros(0, size(X, 2)), 'L', []);
end
[old, at] = ismember(X, known.X, 'rows');
if ~all(old)
    known.X = [known.X; X(~old, :)];
    known.L = [known.L, reshape(gbd.calc.bearing.sliceLife(b(~old), q(~old)), 1, [])];
    [~, at] = ismember(X, known.X, 'rows');
    if any(at == 0)                         % one with a NaN is equal to none
        at(~old) = size(known.X, 1) - nnz(~old) + (1:nnz(~old));
    end
end
L = known.L(at);
known.X = known.X(max(1, end - KEPT + 1):end, :);
known.L = known.L(max(1, end - KEPT + 1):end);

    function M = table(s)
        % A row for each, the numbers of all fields side by side.
        M = cellfun(@(f) vertcat(s.(f)), reshape(fieldnames(s), 1, []), 'UniformOutput', false);
        M = [M{:}];
    end
end
