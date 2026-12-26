function [v, where, rest] = numbersOf(x, name)
%NUMBERSOF The floating-point numbers of a value, and the value without them.
%   [v, where, rest] = numbersOf(x, name) walks the value x (structs, cells, tables and
%   arrays, one in the other) and returns every double and single of it in v, a column,
%   with its place in where ('name.best.mass.total', 'name.best_N{2}.s1.zp(3)'), and the
%   digest (resultHash) of what is left when they are all set to zero: the texts,
%   logicals and integers, the fields and the sizes. Tables and strings go into it by
%   their content, as each MATLAB release stores these objects in its own way.
%   In a struct with a field designs (the valid designs of a run, some thousands of
%   structs of some thousand numbers) this field stands for the total mass of each.
%
%   Shared helper of the tests (not a test itself).

if isstruct(x) && isfield(x, 'designs')
    x.designs = arrayfun(@(d) d.mass.total, x.designs);
end
v = cell(1, 0);
where = cell(1, 0);
rest = resultHash(walk(x, name));
v = vertcat(v{:}, zeros(0, 1));
where = vertcat(where{:}, cell(0, 1));

    function x = walk(x, at)
        if isstruct(x)
            for k = 1:numel(x)
                here = at;
                if ~isscalar(x), here = sprintf('%s(%d)', at, k); end
                for f = reshape(fieldnames(x), 1, [])
                    x(k).(f{1}) = walk(x(k).(f{1}), [here '.' f{1}]);
                end
            end
        elseif iscell(x)
            for k = 1:numel(x)
                x{k} = walk(x{k}, sprintf('%s{%d}', at, k));
            end
        elseif istable(x)
            names = x.Properties.VariableNames;
            x = {'table', names, cellfun(@(f) walk(x.(f), [at '.' f]), names, 'UniformOutput', false)};
        elseif isstring(x)
            x(ismissing(x)) = "<missing>";
            x = {'string', cellstr(x)};
        elseif isfloat(x)
            v{end + 1} = double(full(x(:)));
            if isscalar(x)
                where{end + 1} = {at};
            else
                where{end + 1} = arrayfun(@(k) sprintf('%s(%d)', at, k), (1:numel(x))', 'UniformOutput', false);
            end
            x = zeros(size(x), 'like', x);
        end
    end
end
