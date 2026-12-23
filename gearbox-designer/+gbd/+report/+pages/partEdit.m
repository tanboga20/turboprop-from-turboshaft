function [B, D] = partEdit(E, part, W)
%PARTEDIT The report and the data of a part in the part editor.
%   [B, D] = gbd.report.pages.partEdit(E, part, W) for the list E of the part (gbd.cad.edit),
%   the part as designed and the warnings W (gbd.cad.edit.check): the section drawn to scale,
%   every step and operation, the sizes that differ from the design and the warnings.

broken = any(strcmp({W.severity}, 'error'));
name = {part.name_tr, part.name_en};
if broken
    B = start('cad.partedit', say('edit_lead_broken', name), 'finding', {say('edit_purpose')});
else
    G = gbd.cad.edit.departure(E, part);
    keys = {'edit_lead_same', 'edit_lead_changed'};
    n = numel(G.rows);
    values = {name, n};
    B = start('cad.partedit', say(keys{1 + G.changed}, values{1:1 + G.changed}), '', {say('edit_purpose')});
end
B = gbd.report.doc.add(B, 'inputs', paragraph('from_result'));
items = E.items;
C = cell(numel(items), 3);
for k = 1:numel(items)
    d = gbd.cad.edit.describe(E, items(k));
    C(k, :) = {reshape(d.name, 1, 2), reshape(d.place, 1, 2), reshape(d.size, 1, 2)};
end
heads = {both('cadedit_col_item'), both('cadedit_col_place'), both('cadedit_col_size')};
[b, D] = listed('part_items', say('edit_items_title'), say('edit_items_note'), heads, C, 'Widths', [34 30 36]);
B = gbd.report.doc.add(B, 'results', b);
if ~broken
    if n > 0
        B = gbd.report.doc.add(B, 'results', gbd.report.doc.text(G.text_tr, G.text_en));
        C = cell(n, 5);
        for k = 1:n
            d = G.rows(k);
            C(k, :) = {reshape(d.name, 1, 2), both(['cadedit_f_' regexprep(d.item, '\d+$', '') '_' d.field]), ...
                valueOf(d.design), valueOf(d.edited), gbd.cad.edit.unitOf(d.field)};
        end
        heads = {both('cadedit_col_item'), both('cadedit_col_field'), both('cadedit_col_design'), ...
            both('cadedit_col_edited'), say('col_unit')};
        [b, d] = listed('part_differences', both('cadedit_tab_differences'), say('edit_changed_note'), heads, C, ...
            'Widths', [30 26 16 16 12]);
        B = gbd.report.doc.add(B, 'results', b);
        D(end + 1) = d;
    end
end
B = gbd.report.doc.add(B, 'figures', gbd.report.doc.figure(@(ax, lang) drawn(ax, E, part, W, lang), name));
if isempty(W)
    B = gbd.report.doc.add(B, 'actions', paragraph('edit_no_warning'));
else
    C = arrayfun(@(w) {both(['page_severity_' w.severity]), {w.msg_tr, w.msg_en}, {w.action_tr, w.action_en}}, W(:), ...
        'UniformOutput', false);
    [b, d] = listed('part_warnings', say('warnings_title'), say('warnings_note'), {say('col_severity'), say('col_message'), ...
        say('col_remedy')}, vertcat(C{:}), 'Widths', [10 45 45]);
    [b.title_tr, b.title_en] = deal('');
    B = gbd.report.doc.add(B, 'actions', b);
    D(end + 1) = d;
end
B = gbd.report.doc.add(B, 'limits', paragraph('edit_limits'));
end

function title = drawn(ax, E, part, W, lang)
gbd.cad.edit.draw(ax, E, part, W, '', lang);
title = '';
end

function v = valueOf(v)
% A size as a cell: a number, a word, or a dash for none.
if isempty(v) || (isnumeric(v) && isscalar(v) && isnan(v))
    v = {'–', '–'};
elseif ~isnumeric(v)
    v = char(string(v));
end
end
