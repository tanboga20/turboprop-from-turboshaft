function s = snapshot(res, edits)
%SNAPSHOT What a finished step was done for, kept to say later what has changed.
%   s = gbd.status.snapshot(res, edits) for the design shown (designResult of the shell, with what the
%   page "Housing and planets" added) and the edited parts, the inputs of 'cad.partedit' ([] for none):
%     inputs   the texts of the inputs (gbd.arch.inputTexts)
%     design   the design the search found (gbd.audit.designKey without details)
%     sized    the same with its housing and planet carrier
%     box      the accessory gearbox beside it, as text
%     edits    the edited parts, a field per part with its edits as text

s = struct('inputs', gbd.arch.inputTexts(res.params), 'design', gbd.audit.designKey(res, false), ...
    'sized', gbd.audit.designKey(res), 'box', '', 'edits', struct());
if isfield(res, 'agb') && ~isempty(res.agb)
    s.box = jsonencode(gbd.diff.boxOf(res));
end
if isstruct(edits)
    for f = fieldnames(edits).'
        if startsWith(f{1}, 'items_')
            v = edits.(f{1});
            if istable(v)
                v = table2struct(v);
            end
            if ~isempty(v)
                s.edits.(extractAfter(f{1}, 'items_')) = jsonencode(v);
            end
        end
    end
end
end
