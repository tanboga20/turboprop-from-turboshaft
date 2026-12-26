function t = changed(old, new)
%CHANGED What changed after a step was done, in one sentence.
%   t = gbd.status.changed(old, new) for two snapshots (gbd.status.snapshot): {tr, en}. It names the
%   first cause of these: a material, other inputs, another design of the list, an edited part, the
%   sizes of the housing, the accessory gearbox. {'', ''} when both are the same.

say = @gbd.calc.shared.say;
t = {'', ''};
ids = differing(old.inputs, new.inputs);
mat = ids(startsWith(ids, 'mat_') & ~strcmp(ids, 'mat_flown'));
if ~isempty(ids) && numel(mat) == numel(ids)
    t = say('statuspage_why_material', labels(mat));
elseif ~isempty(ids)
    t = say('statuspage_why_inputs', labels(ids));
elseif ~strcmp(old.design, new.design)
    t = say('statuspage_why_design');
elseif ~isempty(differing(old.edits, new.edits))
    t = say('statuspage_why_edit');
elseif ~strcmp(old.sized, new.sized)
    t = say('statuspage_why_housing');
elseif ~strcmp(old.box, new.box)
    t = say('statuspage_why_box');
end
end

function ids = differing(a, b)
% The fields of two structs that are not the same in both.
ids = union(fieldnames(a), fieldnames(b)).';
same = cellfun(@(f) isfield(a, f) && isfield(b, f) && isequal(a.(f), b.(f)), ids);
ids = ids(~same);
end

function t = labels(ids)
% The names of up to three inputs, in the order of the definitions, and how many more there are.
d = gbd.params.definitions();
d = d(ismember({d.id}, ids));
n = min(3, numel(d));
t = {strjoin({d(1:n).label_tr}, ', '), strjoin({d(1:n).label_en}, ', ')};
if numel(d) > n
    more = gbd.calc.shared.say('statuspage_more', numel(d) - n);
    t = strcat(t, {' '}, more);
end
end
