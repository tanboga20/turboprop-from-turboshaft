function [B, D] = partsList(plan, compare, tool)
%PARTSLIST The report and the data of the parts of a gearbox.
%   [B, D] = gbd.report.pages.partsList(plan, compare, tool) for the part plan plan
%   (gbd.cad.partPlan), the comparison of the parts CATIA has built with it (gbd.cad.compare,
%   [] when none was built) and the id of the tool whose page is written: every part with its
%   number, quantity, material, way of making and mass, planned and, when there is one, read
%   back from CATIA.

[T, S] = gbd.cad.bom(plan, compare, 'tr');
E = gbd.cad.bom(plan, compare, 'en');
n = height(T);
built = ~isempty(compare);
langs = {'tr', 'en'};
B = start(tool, say('parts_lead', n, S.pieces, gbd.calc.shared.short(S.cad_kg)), '', {say('parts_purpose_1'), say('parts_purpose_2')});
C = cell(n, 10);
pair = @(v, k) {char(T.(v)(k)), char(E.(v)(k))};
for k = 1:n
    back = T.mass_readback_kg(k);
    if isnan(back)
        back = [];
    end
    C(k, :) = {char(T.part_no(k)), pair('name', k), T.qty(k), pair('material', k), pair('make_buy', k), ...
        T.mass_each_kg(k), T.mass_total_kg(k), back, pair('mfg_type', k), pair('mfg_evidence', k)};
end
heads = {say('col_part_no'), say('col_part'), say('col_quantity_n'), say('col_material'), say('col_make'), say('col_mass_each'), ...
    say('col_mass_total'), say('col_mass_back'), say('col_way'), say('col_way_why')};
units = {'', '', '', '', '', 'kg', 'kg', 'kg', '', ''};
[~, D] = listed('parts_list', say('parts_title'), say('parts_note'), heads, C, 'Units', units);
use = [1 2 3 4 5 7];
b = listed('x', {'', ''}, {'', ''}, heads(use), C(:, use), 'Units', units(use), 'Widths', [15 32 7 18 13 15]);
B = gbd.report.doc.add(B, 'inputs', paragraph('from_result'));
B = gbd.report.doc.add(B, 'method', {paragraph('parts_method_1'), paragraph('parts_method_2')});
rules = {{}, {}};                                    % the rule of a way once, under the table
for k = 1:n
    for j = 1:2
        t = regexp(C{k, 10}{j}, '^(.*?)\. (?:Kural|Rule): (.*)$', 'tokens', 'once');
        if ~isempty(t)
            C{k, 10}{j} = t{1};
            rules{j}{end + 1} = [gbd.ui.upperFirst(C{k, 9}{j}, langs{j}) ': ' t{2}];
        end
    end
end
made = ~strcmp(cellfun(@(t) t{1}, C(:, 10), 'UniformOutput', false), '');
b2 = listed('x', say('parts_way_title'), {'', ''}, heads([2 9 10]), C(made, [2 9 10]), 'Widths', [36 26 38]);
B = gbd.report.doc.add(B, 'results', {b, b2});
rules = cellfun(@(r) unique(r, 'stable'), rules, 'UniformOutput', false);
if ~isempty(rules{1}) && numel(rules{1}) == numel(rules{2})
    B = gbd.report.doc.add(B, 'results', {paragraph('parts_rules'), gbd.report.doc.text(rules{1}, rules{2})});
end
if built
    B = gbd.report.doc.add(B, 'checks', paragraph('parts_built', S.readback_missing));
else
    B = gbd.report.doc.add(B, 'checks', paragraph('parts_not_built'));
end
B = gbd.report.doc.add(B, 'limits', gbd.report.doc.text(S.note_tr, S.note_en));
end
