function t = listOf(S, engine)
%LISTOF The accessory table of a project: what the page kept, else the list of the engine.
%   t = gbd.agb.listOf(S, engine) for the inputs S of the page (a struct with the field list, a
%   table or what a project file made of it) and the id of the engine is a table of the form of
%   gbd.agb.defaults. A column a file lacks is empty, one it has too many is left out. Without a
%   list the published one of the engine is given.

t = gbd.agb.defaults(engine);
if ~isstruct(S) || ~isfield(S, 'list') || ~istable(S.list)
    return
end
L = S.list;
form = gbd.agb.defaults('');                % every column with its kind, no rows
t = form;
if height(L) == 0
    return
end
t = repmat(gbd.agb.fromPad('MS3325-1', 'tachometer'), height(L), 1);
for c = t.Properties.VariableNames
    name = c{1};
    has = ismember(name, L.Properties.VariableNames);
    if isstring(t.(name))
        x = repmat("", height(L), 1);
        if has
            x = string(L.(name));
            x(ismissing(x)) = "";
        end
    elseif islogical(t.(name))
        x = true(height(L), 1);
        if has
            x = logical(numbers(L.(name)));
        end
    else
        x = NaN(height(L), 1);
        if has
            x = numbers(L.(name));
        end
    end
    t.(name) = x;
end
end

function x = numbers(x)
% A column as numbers, NaN for an empty cell.
if iscell(x)
    x(cellfun(@isempty, x)) = {NaN};
    x = cellfun(@double, x);
end
x = double(x);
end
