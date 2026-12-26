function P = wholePlan(P)
%WHOLEPLAN A part plan as gbd.cad.partPlan made it, from what jsondecode gives back of it.
%   P = wholePlan(P): the lists of the parts are rows again, a number that is not known NaN
%   and a point a row [x y (z)]. job.json has null for NaN, which jsondecode reads as [], and
%   columns for rows. A plan that never went through a file comes back unchanged.

parts = listOf(P.parts);
for k = 1:numel(parts)
    p = parts{k};
    p.surfaces = rows(p.surfaces, {'d', 'z0', 'z1'}, {'center'});
    p.refs = rows(p.refs, {'z'}, {'center'});
    p.instances = rows(p.instances, {'phase'}, {'t', 'explode'});
    p.profile = rows(p.profile, {}, {'c'});
    p.params = rows(p.params, {'value'}, {});
    p.findings = rows(p.findings, {}, {});
    f = listOf(p.features);
    for j = 1:numel(f)
        for name = reshape(fieldnames(f{j}.args), 1, [])
            x = f{j}.args.(name{1});
            if any(strcmp(name{1}, {'profile', 'outline', 'sketch'}))
                x = rows(x, {}, {'c'});
            elseif isstruct(x) || (isnumeric(x) && iscolumn(x))      % no list of numbers there is a column
                x = reshape(x, 1, []);
            end
            f{j}.args.(name{1}) = x;
        end
    end
    p.features = [f{:}];
    for name = {'volume_mm3', 'mass_kg', 'mass_model_kg', 'fill'}
        p.(name{1}) = known(p.(name{1}));
    end
    blank = gbd.cad.newPart(p.id, p.kind);
    for name = {'surfaces', 'refs', 'instances', 'params', 'findings'}
        if isempty(p.(name{1}))
            p.(name{1}) = blank.(name{1});     % an empty list with its fields
        end
    end
    parts{k} = p;
end
P.parts = [parts{:}];
end

function s = rows(s, numbers, points)
c = listOf(s);
for k = 1:numel(c)
    for f = numbers(isfield(c{k}, numbers))
        c{k}.(f{1}) = known(c{k}.(f{1}));
    end
    for f = points(isfield(c{k}, points))
        c{k}.(f{1}) = reshape(c{k}.(f{1}), 1 - isempty(c{k}.(f{1})), []);
    end
end
s = [c{:}];
end

function x = known(x)
if isempty(x)
    x = NaN;
end
end
