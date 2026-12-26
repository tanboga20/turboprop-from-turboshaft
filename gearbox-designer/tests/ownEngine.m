function [reg, missing, T] = ownEngine(id, which, without)
%OWNENGINE The inputs of an engine, entered as a user enters his own.
%   reg = ownEngine(id, 'asked') is a gbd.params.Registry with the engine set to 'custom' and only
%   the inputs the app insists on; reg = ownEngine(id, 'all') has every published value too. The
%   values stand in tests/fixtures/own_engines.csv, each with its document and its kind:
%     published   read in the document named
%     derived     calculated from it as the source says
%     assumed     not published; the source says so
%     chosen      what a user decides
%   Where the library has the engine too, the value "library" stands for that of its example
%   (data/examples.csv): each value is written down in one place.
%   [reg, missing] = ownEngine(...) gives what the app still asks for as gbd.accept.inputsOf does,
%   so that @(id) ownEngine(id, 'all') is an opts.InputsOf of gbd.accept.run.
%   ownEngine(id, which, without) leaves out the input without, as a user forgets one.
%   [~, ~, T] = ownEngine(...) is the table of its rows; ownEngine() lists the ids.
%
%   Shared helper of the tests (not a test itself).

file = fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'own_engines.csv');
names = {'engine', 'param', 'value', 'asked', 'kind', 'source'};
T = readtable(file, delimitedTextImportOptions('Delimiter', ';', 'VariableNames', names, ...
    'VariableTypes', repmat({'string'}, 1, 6), 'DataLines', 2, 'Encoding', 'UTF-8'));
if nargin < 1
    reg = cellstr(unique(T.engine, 'stable'));
    return
end
T = T(T.engine == string(id), :);
assert(height(T) > 0, 'ownEngine: no engine %s', id);
X = gbd.lib.examples();
for k = find(T.value == "library")'
    row = X(X.example == string(id) & X.param == T.param(k), :);
    assert(height(row) == 1, 'ownEngine: the library has no %s of %s', T.param(k), id);
    [T.value(k), T.source(k)] = deal(string(row.value), string(row.source_en));
end
if strcmp(which, 'asked')
    T = T(T.asked == "1", :);
end
if nargin > 2
    T = T(T.param ~= string(without), :);
end
reg = gbd.params.Registry();
reg.set('engine_id', 'custom');
for k = 1:height(T)
    v = str2double(split(T.value(k), ' ')).';
    if any(isnan(v))
        v = char(T.value(k));
    end
    reg.set(char(T.param(k)), v);
end
if nargout > 1
    [reg, missing] = gbd.accept.inputsOf(reg);
end
end
