function L = links(x)
%LINKS What feeds what in a run: the arrows between the steps of its calculation trace.
%   L = gbd.diff.links(x) for a gbd.run result x or its digest (gbd.diff.digest). The
%   arrows are read from the sources the trace gives for the values of each step ('iz:
%   derived.torque', 'parametre: thrust_N'); none is added that no source names. The
%   parameters a parameter is computed from come from its definition
%   (gbd.params.definitions). L is a 1xK struct array with the fields
%     from    a trace step or a parameter
%     to      the trace step that reads the value, or the derived parameter
%     name    the value the arrow carries, as the step names it (the id of the parameter
%             read by a formula)
%     kind    'step'      from a step of the trace to another
%             'input'     from a parameter the user enters to a step
%             'derived'   from a computed parameter to a step
%             'formula'   from a parameter to the parameter computed from it; only those
%                         that reach a step
%   The arrows stand in the order of the trace, the formulas last.

if ~isfield(x, 'rows')
    x = gbd.diff.digest(x);
end
defs = gbd.params.definitions();
derived = strcmp({defs.kind}, 'derived');
steps = {x.steps.id};
L = reshape(struct('from', {}, 'to', {}, 'name', {}, 'kind', {}), 1, 0);
for r = x.rows
    for id = strsplit(r.from, ' ')
        d = find(strcmp({defs.id}, id{1}), 1);
        if any(strcmp(steps, id{1}))
            kind = 'step';
        elseif isempty(d)
            continue                        % a value of the app, of a document or of the step itself
        elseif derived(d)
            kind = 'derived';
        else
            kind = 'input';
        end
        L(end + 1) = struct('from', id{1}, 'to', r.step, 'name', r.name, 'kind', kind); %#ok<AGROW>
    end
end
todo = unique({L(strcmp({L.kind}, 'derived')).from}, 'stable');
done = {};
while ~isempty(todo)
    d = defs(strcmp({defs.id}, todo{1}));
    for id = reshape(d.depends, 1, [])
        L(end + 1) = struct('from', id{1}, 'to', d.id, 'name', id{1}, 'kind', 'formula'); %#ok<AGROW>
        if derived(strcmp({defs.id}, id{1}))
            todo{end + 1} = id{1}; %#ok<AGROW>
        end
    end
    done{end + 1} = d.id; %#ok<AGROW>
    todo = setdiff(todo, done, 'stable');
end
end
