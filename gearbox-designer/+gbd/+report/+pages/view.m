function [B, D] = view(res)
%VIEW The report and the data of the 3-D view of a design.
%   [B, D] = gbd.report.pages.view(res) for a gbd.run result res with a design: the drawing
%   of the gearbox, its description and the masses of its parts.

a = gbd.arch.byCode(res.catalog, res.arch);
d = {a.describe(res.R.best, 'tr'), a.describe(res.R.best, 'en')};
mass = gbd.calc.shared.short(gbd.arch.massOf(res.R.best));
B = start('design.view', say('view_lead', {d{1}.name, d{2}.name}, mass), '', {say('view_purpose')});
rows = {say('view_teeth'), {d{1}.teeth, d{2}.teeth}; say('view_modules'), {d{1}.modules, d{2}.modules}};
if ~isnan(d{1}.offset)
    rows(end + 1, :) = {say('view_offset'), both(@(lang) [gbd.ui.fmt(d{1}.offset, lang) ' mm'])};
end
[b, D] = listed('view_design', say('summary_title'), say('summary_note'), {say('col_quantity'), say('col_value')}, rows, ...
    'Widths', [40 60]);
B = gbd.report.doc.add(B, 'results', b);
[b, m] = massRows(res);
if ~isempty(b)
    D(end + 1) = m;
    B = gbd.report.doc.add(B, 'results', b);
end
B = gbd.report.doc.add(B, 'inputs', paragraph('from_result'));
B = gbd.report.doc.add(B, 'figures', drawing(res, 'gearbox_3d.png', say('fig_3d')));
B = gbd.report.doc.add(B, 'limits', paragraph('view_limits'));
end
