function file = cadProductReport(X, folder, change)
%CADPRODUCTREPORT The report CATIA would write of a product that came out as planned.
%   file = cadProductReport(X, folder)
%   file = cadProductReport(X, folder, {pattern, replacement, ...})
%
%   X is a product of gbd.cad.assemblyPlan or that of gbd.cad.fastenerPlan. The report goes to folder/GeriOkuma/<X.file>.csv,
%   its lines changed by regexprep with each pair of pattern and replacement.
%
%   Shared helper of the tests (not a test itself).

row = @(varargin) strjoin([{X.file}, varargin], ';');
numbers = @(M) strjoin(compose('%.15g', M), ' ');
line = {'part;item;name;type;value', row('start', '', '', '2026-01-02T03:04:05'), ...
    row('part_number', X.file, '', '1')};
for c = X.constraints
    line{end + 1} = row('constraint', c.name, c.type, 'ok'); %#ok<AGROW>
end
if isfield(X, 'joints')
    for c = X.ties
        line{end + 1} = row('joint', c.name, 'rigid', 'ok'); %#ok<AGROW>
    end
    for c = X.joints
        line{end + 1} = row('joint', c.name, 'revolute', 'ok'); %#ok<AGROW>
    end
    for t = X.check_s
        M = gbd.cad.motionPlaces(X, t);
        for k = 1:size(M, 1)
            line{end + 1} = row('motion', X.instances(k).name, sprintf('%.10g', t), numbers(M(k, :))); %#ok<AGROW>
        end
    end
end
for q = X.instances
    line{end + 1} = row('instance', q.name, q.partNo, numbers(q.M)); %#ok<AGROW>
end
if X.clashes
    line{end + 1} = row('clashes', '', '', '0');
end
if isfield(X.instances, 'standard')                          % the assembly with its bolts
    line{end + 1} = row('catalogue', '', '', '1');
    [~, k] = unique({X.instances.file}, 'stable');
    for q = X.instances(k(2:end))
        line{end + 1} = row('piece', q.file, [q.standard ' ' q.size], 'ok'); %#ok<AGROW>
    end
end
line = [line, {row('saved', ['CAD\' X.file '.CATProduct'], '', '1'), row('closed', '', '', '1'), ...
    row('end', '', '', '9.5')}];
if nargin > 2
    for k = 1:2:numel(change)
        line = regexprep(line, change{k}, change{k + 1});
    end
end
if ~isfolder(fullfile(folder, 'GeriOkuma'))
    mkdir(fullfile(folder, 'GeriOkuma'));
end
file = fullfile(folder, 'GeriOkuma', [X.file '.csv']);
gbd.io.writeAtomic(file, strjoin([line, {''}], sprintf('\r\n')));
end
