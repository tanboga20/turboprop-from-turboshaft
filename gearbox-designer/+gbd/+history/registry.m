function [reg, notes] = registry(e)
%REGISTRY The inputs of a run of the history as the parameter model a run takes.
%   [reg, notes] = gbd.history.registry(e) for an entry e of the history
%   (gbd.history.empty): a new gbd.params.Registry with every input and its source as the
%   run had them. An input the entry lacks, and a value the definitions no longer take, are
%   those of a fresh window; a run of a version without the engine's own data gets them
%   (gbd.lib.ownValues), and one made before the face width ratio was an input has it
%   searched (gbd.lib.earlierWidth). notes is a struct array with msg_tr and msg_en, one per
%   value that is not what the run had: those two word them, and those left out are named here.

[values, sources, own] = gbd.lib.ownValues(e.inputs.values, e.inputs.sources);
[~, width] = gbd.lib.earlierWidth(values);
own = [reshape(own, 1, []), width];
notes = reshape(struct('msg_tr', {own.msg_tr}, 'msg_en', {own.msg_en}), 1, []);
reg = gbd.params.Registry();
for d = gbd.params.definitions()
    if strcmp(d.kind, 'derived') || ~isfield(values, d.id)
        continue
    end
    [v, src] = deal(values.(d.id), '');
    if isfield(sources, d.id)
        src = char(sources.(d.id));
    end
    try
        if isempty(v) || isnumeric(v) && isscalar(v) && isnan(v)
            reg.set(d.id, [], src);                 % what was decided about it stays
        else
            reg.set(d.id, v, src);
        end
    catch
        t = gbd.calc.shared.say('comparepage_refused', {d.label_tr, d.label_en});
        notes(end + 1) = struct('msg_tr', t{1}, 'msg_en', t{2}); %#ok<AGROW>
    end
end
end
