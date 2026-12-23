function sets = designSets(res)
%DESIGNSETS The blanks of a design that are cut from bar, for the bar cutting plan.
%   sets = gbd.calc.cutplan.designSets(res): one set with the fields label_tr, label_en, values
%   and entry. values.blanks is the table of the page with a row per blank: the diameter and
%   length of gbd.prod.blank and the quantity of the part in one gearbox, for every part of
%   gbd.cad.partPlan(res) that gbd.cad.manufacturingType makes from bar. Equal blanks share a
%   row; the lengths are rounded up to 0.01 mm, the step of the page. entry has no field: the
%   blanks belong to the part plan, not to a step of the calculation. An empty result, a run
%   without a design and a design without such parts give a 0x0 array with these fields.

sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
if ~(isstruct(res) && isscalar(res) && isfield(res, 'ok') && isequal(res.ok, true))
    return
end
rows = zeros(0, 3);
names = cell(0, 2);
for p = reshape(gbd.cad.partPlan(res).parts, 1, [])
    if ~any(strcmp(p.kind, {'gear', 'ring', 'shaft', 'pin', 'carrier'})) || strcmp(p.make_buy, 'buy') ...
            || ~strcmp(gbd.cad.manufacturingType(p).type, 'bar')
        continue
    end
    B = gbd.prod.blank(p, 'bar');
    size_ = ceil(round([B.D, B.L] * 100, 6)) / 100;
    k = find(all(rows(:, 1:2) == size_, 2), 1);
    if isempty(k)
        rows(end + 1, :) = [size_, p.qty]; %#ok<AGROW>
    else
        rows(k, 3) = rows(k, 3) + p.qty;
    end
    names(end + 1, :) = {p.name_tr, p.name_en}; %#ok<AGROW>
end
if isempty(rows)
    return
end
S = gbd.calc.cutplan.spec();
blanks = S.inputs(strcmp({S.inputs.id}, 'blanks')).default;
blanks{:, :} = NaN;
rows = sortrows(rows);
blanks{1:size(rows, 1), :} = rows;
label = gbd.calc.shared.say('cutplan_set_label', {strjoin(names(:, 1), ', '), strjoin(names(:, 2), ', ')});
sets = struct('label_tr', label{1}, 'label_en', label{2}, 'values', struct('blanks', {blanks}), 'entry', struct());
end
