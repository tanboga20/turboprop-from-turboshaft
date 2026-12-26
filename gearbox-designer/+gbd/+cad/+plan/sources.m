function p = sources(p, map)
%SOURCES The parameters of a part name the fields of the design they come from.
%   p = gbd.cad.plan.sources(p, map): the builders of gbd.cad.part name the argument of
%   their call ('spec.d_o', 's.ds, s.dp'). map is a cell with the rows {from, to}: a source
%   that is from becomes to; a from that ends in '.' stands for every name that starts with
%   it, each name of a list by itself.

for k = 1:numel(p.params)
    s = p.params(k).source;
    at = find(strcmp(map(:, 1), s), 1);
    if ~isempty(at)
        p.params(k).source = map{at, 2};
        continue
    end
    names = strsplit(s, ', ');
    for j = 1:numel(names)
        for r = 1:size(map, 1)
            [from, to] = map{r, :};
            if from(end) == '.' && startsWith(names{j}, from)
                names{j} = [to, names{j}(numel(from) + 1:end)];
                break
            end
        end
    end
    p.params(k).source = strjoin(names, ', ');
end
end
