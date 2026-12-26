function [reg, missing] = inputsOf(engine, T)
%INPUTSOF The inputs of a design for an engine of the library, and what is missing.
%   [reg, missing] = gbd.accept.inputsOf(engine)
%   [reg, missing] = gbd.accept.inputsOf(engine, T)   T instead of gbd.lib.examples (tests)
%   [reg, missing] = gbd.accept.inputsOf(reg)         what the inputs entered in reg still lack:
%                                                     an engine of the user, which is in no library
%
%   engine is an id of gbd.lib.engines. reg is a gbd.params.Registry with the inputs of the
%   first example of the example library that takes this engine (gbd.lib.applyExample). An
%   engine without an example gets its own library values alone (gbd.lib.applyEngine).
%   Nothing is filled from another engine.
%   missing is a 1xK struct array, one element per input a design cannot start without:
%     id                  the input; 'example' when the engine has no example
%     label_tr, label_en  its name
%     why_tr, why_en      why it is needed and where one finds it: as the inputs name it, else
%                         the help text of the input
%   Error gbd:lib:unknown for an engine the library does not have.

missing = reshape(struct('id', {}, 'label_tr', {}, 'label_en', {}, 'why_tr', {}, 'why_en', {}), 1, 0);
if isa(engine, 'gbd.params.Registry')
    reg = engine;
    missing = lacks(reg, missing);
    return
end
if nargin < 2
    T = gbd.lib.examples();
end
reg = gbd.params.Registry();
listed = T.example(T.param == "name_tr");
k = find(T.param == "engine_id" & T.value == string(engine) & ismember(T.example, listed), 1);
if isempty(k)
    gbd.lib.applyEngine(reg, engine);
    reg.set('engine_id', engine);
    label = gbd.calc.shared.say('accept_missing_example');
    why = gbd.calc.shared.say('accept_missing_example_why');
    missing(1) = struct('id', 'example', 'label_tr', label{1}, 'label_en', label{2}, ...
        'why_tr', why{1}, 'why_en', why{2});
else
    gbd.lib.applyExample(reg, T.example(k), T);
end
missing = lacks(reg, missing);
end

function missing = lacks(reg, missing)
% The inputs a design of reg cannot start without, after those already named.
defs = gbd.params.definitions();
if ismethod(reg, 'missing')                     % data the inputs themselves name as needed
    for m = reshape(reg.missing(), 1, [])
        if m.blocks
            missing(end + 1) = entry(defs, m.id, strtrim([m.why_tr ' ' m.where_tr]), ...
                strtrim([m.why_en ' ' m.where_en])); %#ok<AGROW>
        end
    end
end
for d = defs(~strcmp({defs.kind}, 'derived'))
    if isempty(reg.value(d.id)) && ~any(strcmp({missing.id}, d.id))
        why = gbd.calc.shared.say(['help_' d.id]);
        missing(end + 1) = entry(defs, d.id, why{:}); %#ok<AGROW>
    end
end
end

function m = entry(defs, id, why_tr, why_en)
d = defs(strcmp({defs.id}, id));
m = struct('id', id, 'label_tr', d.label_tr, 'label_en', d.label_en, 'why_tr', why_tr, 'why_en', why_en);
end
