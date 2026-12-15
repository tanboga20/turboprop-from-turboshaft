function applyExample(reg, id, T)
%APPLYEXAMPLE Write an example of the example library to the registry.
%   gbd.lib.applyExample(reg, id) fills every input of the three steps from the example
%   id of gbd.lib.examples: engine_id with the source "örnek: <id> (<source>)", then the
%   engine and the propeller entries the example names (gbd.lib.applyEngine,
%   gbd.lib.applyPropeller, with their library sources), then every other value of the
%   example with the source "örnek: <id> (<source>)". Each input comes from one row, so
%   the example writes every input again and no value of an earlier choice stays in
%   force; an optional input the example gives as NaN is not given (source '').
%   gbd.lib.applyExample(reg, id, T) takes the example from the table T instead, a table
%   of the form gbd.lib.examples returns (tests).
%   Error gbd:lib:unknown for an id without rows, gbd:lib:example for an id without a
%   name (the stage-level case pt6_ts1, which validation reads); neither writes anything.
if nargin < 3
    T = gbd.lib.examples();
end
R = T(T.example == string(id), :);
if isempty(R)
    error('gbd:lib:unknown', 'Bilinmeyen örnek: %s.', string(id));
end
if ~any(R.param == "name_tr")
    error('gbd:lib:example', '%s listedeki örneklerden biri değil (adı yok).', string(id));
end
src = @(k) sprintf('örnek: %s (%s)', R.example(k), R.source(k));
k = find(R.param == "engine_id", 1);
reg.set('engine_id', R.typed{k}, src(k));
gbd.lib.applyEngine(reg, R.typed{k});
gbd.lib.applyPropeller(reg, R.typed{find(R.param == "propeller_id", 1)});
for k = find(~ismember(R.param, ["name_tr" "name_en" "engine_id" "propeller_id"]))'
    reg.set(char(R.param(k)), R.typed{k}, src(k));
end
end
