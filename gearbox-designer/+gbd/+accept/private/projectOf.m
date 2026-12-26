function P = projectOf(C)
%PROJECTOF The project of the design (gbd.project.encode): every input with its source and the
%   inputs of the calculators.

inputs = gbd.project.inputsOf(C.reg);
tools = containers.Map('KeyType', 'char', 'ValueType', 'any');
for x = calcRuns(C)
    tools(x.entry.id) = struct('inputs', x.in);     % a project holds one calculation of a tool
end
P = struct('schema', 'rgbproj', 'version', 2, 'units', 'SI-mm', 'language', C.lang, ...
    'design', struct('inputs', inputs), 'tools', tools, 'ui', struct('lastTool', 'design.result'));
end
