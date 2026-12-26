function inputs = inputsOf(reg)
%INPUTSOF The inputs of a design as a project file holds them (gbd.project.encode).
%   inputs = gbd.project.inputsOf(reg) gives one field per input id of the registry reg
%   (gbd.params.Registry): a struct of value ([] for one not given) and source. A quantity
%   that belongs to the engine and its installation (gbd.lib.origins) has beside them
%     origin   where the value comes from ('published', 'family', 'estimate' ...)
%     choice   'entered', 'estimated', 'without', or '' while nothing is decided
S = reg.toStruct();
defs = gbd.params.definitions();
defs = defs(~strcmp({defs.kind}, 'derived'));
sources = struct();
inputs = struct();
for d = defs
    v = S.(d.id);
    if isnumeric(v) && isscalar(v) && isnan(v)
        v = [];                                     % an optional input not given
    end
    sources.(d.id) = char(reg.source(d.id));
    inputs.(d.id) = struct('value', {v}, 'source', sources.(d.id));
end
if isempty(S.mission_mode)
    return
end
for o = gbd.lib.origins(S, sources)
    inputs.(o.id).origin = o.origin;
    inputs.(o.id).choice = o.choice;
end
end
