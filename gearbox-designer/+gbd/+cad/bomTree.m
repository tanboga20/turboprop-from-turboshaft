function N = bomTree(T, S)
%BOMTREE The product tree of a bill of materials: gearbox, groups, parts.
%   N = gbd.cad.bomTree(T, S), T and S of gbd.cad.bom. One row per place of the tree, texts
%   in S.lang:
%     position        '1' the gearbox, '1.2' its second group, '1.2.3' the third part there
%     level           1, 2 or 3
%     part_no, name   part_no '' above level 3
%     qty             number of pieces, of a gearbox or a group the sum of those below
%     mass_total_kg   mass of all pieces, NaN unless each is known
%     note            why the mass is not known, else ''
%   The groups are those of the part numbers (gbd.cad.newPart), in their order: the gear
%   stages, shafts, housing and bought parts; one without parts takes no position.

lang = S.lang;
t = @(id) gbd.ui.str(['cadbom_' id], lang);
names = bomColumns('tree', lang);
groups = unique(T.group).';
rows = {"1", 1, "", string(sprintf(t('product'), S.project, S.arch)), sum(T.qty), ...
    sum(T.mass_total_kg), string(S.(['cad_reason_' lang]))};
for g = 1:numel(groups)
    in = find(T.group == groups(g)).';
    name = t(sprintf('group_%d', groups(g)));
    if groups(g) == 1 && ~any(groups == 2)
        name = t('group_single');
    end
    without = in(isnan(T.mass_total_kg(in)));
    note = "";
    if ~isempty(without)
        note = string(sprintf(t('reason_cad'), gbd.ui.fmt(numel(without), lang), ...
            strjoin(T.name(without), ', ')));
    end
    place = sprintf('1.%d', g);
    rows(end + 1, :) = {string(place), 2, "", string(name), sum(T.qty(in)), sum(T.mass_total_kg(in)), note}; %#ok<AGROW>
    for j = 1:numel(in)
        k = in(j);
        note = "";
        if isnan(T.mass_total_kg(k))
            note = string(t('reason_part'));
        end
        rows(end + 1, :) = {string(sprintf('%s.%d', place, j)), 3, T.part_no(k), T.name(k), T.qty(k), ...
            T.mass_total_kg(k), note}; %#ok<AGROW>
    end
end
N = cell2table(rows, 'VariableNames', names);
end
