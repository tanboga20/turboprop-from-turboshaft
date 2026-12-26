function same_numbers(varargin)
for w = varargin
    one(w{1});
end
end

function one(what)
% Writes the numbers of a design (or, for 'inputs', of every start value and rule) into ci_out, to the last bit.
if ~isfolder('ci_out'), mkdir('ci_out'); end
f = fopen(fullfile('ci_out', ['numbers_' what '.txt']), 'w');
done = onCleanup(@() fclose(f));
if strcmp(what, 'inputs')
    put(f, 'rgb_inputs', rgb_inputs());
    put(f, 'studyCase', gbd.lib.studyCase());
    put(f, 'rules', gbd.cad.rule().value);
    put(f, 'drawnRules', gbd.arch.layout.drawnRules());
    put(f, 'size_limits', gbd.size.limits());
    d = dir(fullfile('+gbd', '+calc', '+*'));
    for k = 1:numel(d)
        tool = d(k).name(2:end);
        if isfile(fullfile(d(k).folder, d(k).name, 'spec.m'))
            put(f, ['spec_' tool], gbd.calc.defaults(gbd.calc.(tool).spec()));
        end
    end
    defs = gbd.params.definitions();
    put(f, 'definitions', {defs.default});
    for t = [24 100 124.5 150]
        put(f, sprintf('strength_%g', t), {gbd.calc.housingfea.strengthAt(t), gbd.calc.housingfea.strengthAt(t, 'WE43')});
    end
    k = gbd.audit.criteria();
    put(f, 'criteria', {k.limit});
    fprintf(f, 'end\n');
    return
end
reg = gbd.params.Registry();
gbd.lib.applyExample(reg, what);
res = gbd.goal.withNear(gbd.size.settle(gbd.run(reg)));
L = res.R.best;
fprintf(f, 'arch %s\nmass %s %.6f\n', res.arch, num2hex(gbd.arch.massOf(L)), gbd.arch.massOf(L));
x = leaves(L, 'best', {}, 0);
z = ~cellfun(@isempty, regexp(x(:, 1), '\.(z\w{0,3}|N|m|mn|b\d?)$', 'once')) & cellfun(@isscalar, x(:, 2));
for k = reshape(find(z), 1, [])
    fprintf(f, '%s %.6g\n', x{k, 1}, x{k, 2});
end
for n = reshape(fieldnames(L), 1, [])
    put(f, ['best_' n{1}], L.(n{1}));
end
A = gbd.audit.run(res, struct('tier', 'fast', 'limits', struct()));
for r = reshape(A.rows, 1, [])
    fprintf(f, 'row %s %s %s %s\n', r.id, bits(r.value), bits(r.limit), bits(r.margin));
end
fprintf(f, 'end\n');
end

function t = bits(v)
if isnumeric(v) && isscalar(v)
    t = num2hex(double(v));
else
    t = sprintf('%s%d', class(v), numel(v));
end
end

function put(f, name, v)
% One line: how many numbers are in v and the checksum of all their bits.
x = leaves(v, name, {}, 0);
md = java.security.MessageDigest.getInstance('MD5');
n = 0;
for k = 1:size(x, 1)
    v = double(x{k, 2}(:));
    n = n + numel(v);
    md.update(uint8(x{k, 1}));
    if ~isempty(v)
        md.update(typecast(v, 'uint8'));
    end
end
fprintf(f, 'sum %s %d %s\n', name, n, sprintf('%02x', typecast(md.digest(), 'uint8')));
end

function x = leaves(v, name, x, depth)
if depth > 14
    return
end
if isnumeric(v) || islogical(v)
    x(end + 1, :) = {name, real(double(v))};
elseif isstruct(v)
    for k = 1:numel(v)
        for n = reshape(sort(fieldnames(v)), 1, [])
            if ~any(strcmp(n{1}, {'seconds', 'time', 'took'}))
                x = leaves(v(k).(n{1}), sprintf('%s.%s', name, n{1}), x, depth + 1);
            end
        end
    end
elseif iscell(v)
    for k = 1:numel(v)
        x = leaves(v{k}, sprintf('%s{%d}', name, k), x, depth + 1);
    end
elseif istable(v)
    x = leaves(table2struct(v), name, x, depth + 1);
end
end
