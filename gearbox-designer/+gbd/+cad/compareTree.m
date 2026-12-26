function C = compareTree(P, file)
%COMPARETREE The parts in the product tree of a CATIA assembly against the parts list.
%   C = gbd.cad.compareTree(P, file): P the part plan, whose qty the bill of materials
%   lists, as made or as jsondecode gives it back; file the report of the assembly
%   (gbd.cad.readback), whose rows name its own file as their part, with one row instance per
%   part in the tree. With the oil system file is a cell: the report of the assembly and that
%   of the product of the oil system in it (gbd.cad.assemblyPlan). The parts of that system
%   which stand beside the gearbox, P.oil.beside, are in no tree and are not looked for.
%
%   Fields of C:
%     state     'finding' when a row is one, else 'not_evaluated' when a row is, else 'pass'
%     rows      gbd.calc.check rows: report and error_<k> as gbd.cad.compare has them,
%               quantity_<part id> (value the number in the tree, limit that of the list) and
%               others, the parts of the tree the list does not have
%     planned, created   parts of the list, and those with the right number in the tree
%     text_tr, text_en   'parts in the product tree = parts list: 14/14'
%   A tree part belongs to the part of the plan whose partNo (letters outside ASCII read as
%   '?'), file or id it bears.
%   Without a whole report C has no other row than report and is not evaluated.

parts = listOf(P.parts);
if isfield(P, 'oil') && ~isempty(P.oil)
    beside = cellstr(P.oil.beside);
    parts = parts(~cellfun(@(p) any(strcmp(p.id, beside)), parts));
end
file = reshape(cellstr(file), 1, []);
[~, name] = cellfun(@fileparts, file, 'UniformOutput', false);
C.rows = [];
whole = true;
found = {};
for k = 1:numel(file)
    [RB, rows] = reportRows(file{k}, name(k));
    whole = whole && RB.complete;
    C.rows = [C.rows, rows];
    if RB.complete
        found = [found, reshape({RB.instances.partNo}, 1, [])]; %#ok<AGROW>
    end
end
found = found(~ismember(found, name));     % the product of the oil system in the assembly
created = 0;
if whole
    known = false(size(found));
    for k = 1:numel(parts)
        p = parts{k};
        on = ismember(found, {p.partNo, regexprep(p.partNo, '[^ -~]', '?'), p.file, p.id});
        known = known | on;
        [state, why] = deal('pass', {'', ''});
        if nnz(on) ~= p.qty
            state = 'finding';
            why = gbd.calc.shared.say('cadcompare_quantity_differs', nnz(on), p.qty);
        end
        created = created + strcmp(state, 'pass');
        C.rows(end + 1) = gbd.calc.check(['quantity_' p.id], ...
            gbd.calc.shared.say('cadcompare_quantity', {p.name_tr, p.name_en}), ...
            state, nnz(on), p.qty, '', why);
    end
    [state, why] = deal('pass', {'', ''});
    if ~all(known)
        state = 'finding';
        why = gbd.calc.shared.say('cadcompare_others_found', strjoin(unique(found(~known), 'stable'), ', '));
    end
    C.rows(end + 1) = gbd.calc.check('others', gbd.calc.shared.say('cadcompare_others'), state, ...
        nnz(~known), 0, '', why);
end
C.state = gbd.calc.shared.overallState(C.rows);
C.planned = numel(parts);
C.created = created;
text = gbd.calc.shared.say('cadcompare_tree', sprintf('%d/%d', created, C.planned));
[C.text_tr, C.text_en] = text{:};
end
