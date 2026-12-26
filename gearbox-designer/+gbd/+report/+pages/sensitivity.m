function [B, D] = sensitivity(R)
%SENSITIVITY The report and the data of a sensitivity sweep.
%   [B, D] = gbd.report.pages.sensitivity(R) for a result R of gbd.sens.run: what happened to
%   the mass when each input was changed alone, the input with the largest effect first.

V = gbd.sens.variables();
name = @(id) {V(strcmp({V.id}, id)).label_tr, V(strcmp({V.id}, id)).label_en};
d = [R.rows.dMass_pct];
if isempty(d) || all(isnan(d))
    B = start('design.sensitivity', say('sens_lead_none', 100 * R.delta), '', {say('sens_purpose')});
elseif max(abs(d)) < 0.05
    B = start('design.sensitivity', say('sens_lead_same', 100 * R.delta), '', {say('sens_purpose')});
else
    [~, k] = max(abs(d));
    B = start('design.sensitivity', say('sens_lead', name(R.rows(k).id), 100 * R.delta, gbd.calc.shared.short(abs(d(k)))), '', ...
        {say('sens_purpose')});
end
T = {gbd.sens.table(R, 'tr', 'cell'), gbd.sens.table(R, 'en', 'cell')};
C = cell(size(T{1}.cells));
for k = 1:numel(C)
    a = T{1}.cells{k};
    C{k} = a;
    if ~isnumeric(a)
        C{k} = {gbd.ui.prose(a, 'plain'), gbd.ui.prose(T{2}.cells{k}, 'plain')};
    end
end
heads = cellfun(@(a, b) {gbd.ui.prose(a, 'plain'), gbd.ui.prose(b, 'plain')}, T{1}.heads, T{2}.heads, 'UniformOutput', false);
wide = {[22 11 10 12 9 12 8 16], [20 10 9 11 8 11 7 9 15]; ...
    [20 10 9 11 8 11 7 10 14], [18 9 8 10 8 10 7 8 9 13]};      % with the way below, with the deviation right
has = ismember({'way', 'deviation'}, T{1}.keys);
[b, D] = listed('sensitivity_rows', say('sens_title'), say('sens_note'), heads, C, 'Widths', wide{1 + has(1), 1 + has(2)});
B = gbd.report.doc.add(B, 'inputs', paragraph('sens_inputs', 100 * R.delta));
how = 'sens_method';
if isfield(R, 'held') && R.held             % the gears of a chosen design stay
    how = 'sens_method_held';
elseif isfield(R, 'way') && strcmp(R.way, 'teeth')
    how = 'sens_method_teeth';
end
B = gbd.report.doc.add(B, 'method', paragraph(how));
if isfield(R, 'not_given')
    for w = reshape(R.not_given, 1, [])
        B = gbd.report.doc.add(B, 'inputs', gbd.report.doc.text(w.reason_tr, w.reason_en));
    end
end
B = gbd.report.doc.add(B, 'results', {b, gbd.report.doc.text(T{1}.notes, T{2}.notes)});
B = gbd.report.doc.add(B, 'figures', gbd.report.doc.figure(@(ax, lang) drawn(ax, R, lang), say('sens_fig')));
B = gbd.report.doc.add(B, 'limits', paragraph('sens_limits'));
D = [D, gbd.report.drawnData(@(ax, lang) drawn(ax, R, lang), 'tr', 'Id', 'sensitivity_drawing', 'Title', say('sens_fig'))];
end

function title = drawn(ax, R, lang)
gbd.sens.tornado(ax, R, lang);
title = '';
end
