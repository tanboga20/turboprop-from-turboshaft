function notes = originNotes(inputs, reg)
%ORIGINNOTES The engine values of a project whose origin is another one now.
%   notes = gbd.project.originNotes(inputs, reg) compares the origin that a project file
%   keeps for each value (inputs, design.inputs of gbd.project.read) with the origin the
%   app finds for it now, when reg holds the inputs of the file. They differ when the
%   library has changed since the file was saved: a value that was the engine's published
%   one then may be an entered one now. notes is a struct array with the fields code
%   ('origin'), msg_tr and msg_en, one per value that differs; empty for a file of version
%   1, which keeps no origin.
notes = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
now = gbd.project.inputsOf(reg);
defs = gbd.params.definitions();
for id = reshape(fieldnames(inputs), 1, [])
    e = inputs.(id{1});
    if ~isfield(e, 'origin') || ~isfield(now, id{1}) || ~isfield(now.(id{1}), 'origin') ...
            || strcmp(e.origin, now.(id{1}).origin)
        continue
    end
    d = defs(strcmp({defs.id}, id{1}));
    say = @(lang) sprintf(gbd.ui.str('project_note_origin', lang), d.(['label_' lang]), ...
        gbd.lib.originName(e.origin, lang), gbd.lib.originName(now.(id{1}).origin, lang));
    notes(end + 1) = struct('code', 'origin', 'msg_tr', say('tr'), 'msg_en', say('en')); %#ok<AGROW>
end
end
