function r = projectStep(C)
%PROJECTSTEP The project file: every input of the design with its source and the inputs of
%   the calculators, written and read back.

defs = gbd.params.definitions();
inputs = struct();
for d = defs(~strcmp({defs.kind}, 'derived'))
    v = C.reg.value(d.id);
    if isnumeric(v) && isscalar(v) && isnan(v)
        v = [];                                     % an optional input not given
    end
    inputs.(d.id) = struct('value', {v}, 'source', char(C.reg.source(d.id)));
end
tools = containers.Map('KeyType', 'char', 'ValueType', 'any');
for x = calcRuns(C)
    tools(x.entry.id) = struct('inputs', x.in);     % a project holds one calculation of a tool
end
P = struct('schema', 'rgbproj', 'version', 1, 'units', 'SI-mm', 'language', C.lang, ...
    'design', struct('inputs', inputs), 'tools', tools, 'ui', struct('lastTool', 'design.result'));
file = fullfile(C.folder, 'proje.rgbproj.json');
gbd.project.write(file, P);
[Q, notes] = gbd.project.read(file, C.lang);
items = readItem('proje.rgbproj.json', isempty(notes) && strcmp(gbd.project.encode(Q), gbd.project.encode(P)));
r = gbd.accept.outcome(items, [], [], {file});
end
